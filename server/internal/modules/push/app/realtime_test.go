package app

import (
	"context"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

type resolvingNotifierStub struct {
	notifierStub
	resolved []resolvedNotification
}

type resolvedNotification struct {
	message domain.Message
	resolve RecipientResolver
}

func (stub *resolvingNotifierStub) NotifyResolved(message domain.Message, resolve RecipientResolver) {
	stub.resolved = append(stub.resolved, resolvedNotification{message: message, resolve: resolve})
}

type poolDirectoryStub struct {
	query domain.PoolQuery
	ids   []int
}

func (stub *poolDirectoryStub) PoolDriverIDs(_ context.Context, query domain.PoolQuery) ([]int, error) {
	stub.query = query
	return stub.ids, nil
}

type inboxStub struct {
	saved []domain.InboxNotification
	err   error
}

func (stub *inboxStub) SaveDelivered(_ context.Context, notification domain.InboxNotification) error {
	stub.saved = append(stub.saved, notification)
	return stub.err
}

var _realtimeNow = time.Date(2026, 12, 19, 10, 0, 0, 0, time.UTC)

func newRealtimeTest() (*RealtimeNotifications, *resolvingNotifierStub, *poolDirectoryStub) {
	notifier := &resolvingNotifierStub{}
	drivers := &poolDirectoryStub{ids: []int{8, 9}}
	notifications := NewRealtimeNotifications(notifier, drivers, nil, RealtimeConfig{MinDriverCredits: 5, SeatsPerDriver: 5}, nil)
	notifications.now = func() time.Time { return _realtimeNow }
	return notifications, notifier, drivers
}

func mustEnvelope(t *testing.T, eventType event.Type, scope event.Scope, payload map[string]any) event.Envelope {
	t.Helper()
	envelope, err := event.New(event.NewID(), eventType, _realtimeNow, scope, payload)
	if err != nil {
		t.Fatalf("event.New() error = %v", err)
	}
	return envelope
}

func TestPoolRideRequestNotifiesOnlineDrivers(t *testing.T) {
	notifications, notifier, drivers := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideOfferCreated, event.Scope{PassengerID: "3", DriverPool: true}, map[string]any{
		"session": map[string]any{
			"id": 41, "passenger_id": 3, "pickup_name": "Plaza", "dropoff_name": "Airport",
			"offered_fare": 13000, "passenger_count": 3, "status": "open", "expires_at": _realtimeNow.Add(25 * time.Second),
		},
	}))
	if len(notifier.resolved) != 1 || len(notifier.sent) != 0 {
		t.Fatalf("resolved = %d sent = %d", len(notifier.resolved), len(notifier.sent))
	}
	got := notifier.resolved[0]
	if got.message.Title != "Passenger offered ₱130.00" || got.message.Body != "Plaza to Airport" ||
		got.message.Channel != domain.ChannelRides || got.message.TTL != 25*time.Second ||
		got.message.Tag != "ride-request-41" || got.message.Data["session_id"] != "41" {
		t.Fatalf("message = %+v", got.message)
	}
	ids, err := got.resolve(context.Background())
	if err != nil || len(ids) != 2 {
		t.Fatalf("resolve() = %v, %v", ids, err)
	}
	if drivers.query.MinCreditBalance != 5 || drivers.query.Limit != _poolDriverLimit ||
		drivers.query.PassengerCount != 3 || drivers.query.SeatLimit != 5 ||
		!drivers.query.OnlineSince.Equal(_realtimeNow.Add(-_poolOnlineWindow)) {
		t.Fatalf("query = %+v", drivers.query)
	}
}

func TestTargetedRideRequestNotifiesOnlyThatDriver(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideOfferCreated, event.Scope{PassengerID: "3", DriverID: "12"}, map[string]any{
		"session": map[string]any{"id": 42, "passenger_id": 3, "target_driver_id": 12, "offered_fare": 9000},
	}))
	if len(notifier.sent) != 1 || len(notifier.resolved) != 0 {
		t.Fatalf("sent = %d resolved = %d", len(notifier.sent), len(notifier.resolved))
	}
	got := notifier.sent[0]
	if got.userIDs[0] != 12 || got.message.Title != "Passenger offered ₱90.00" ||
		got.message.Body != "Request for you" || got.message.TTL != _defaultRequestTTL {
		t.Fatalf("notification = %+v", got)
	}
}

func TestRideRequestIgnoresOtherPayloads(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideOfferCreated, event.Scope{PassengerID: "3"}, map[string]any{
		"ride": map[string]any{"id": 5},
	}))
	if len(notifier.sent)+len(notifier.resolved) != 0 {
		t.Fatalf("unexpected notifications: %+v %+v", notifier.sent, notifier.resolved)
	}
}
