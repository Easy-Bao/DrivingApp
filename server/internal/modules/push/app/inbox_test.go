package app

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

type outboxStub struct {
	items []domain.InboxNotification
	err   error
	limit int
}

func (stub *outboxStub) ClaimUnpushedNotifications(_ context.Context, limit int) ([]domain.InboxNotification, error) {
	stub.limit = limit
	return stub.items, stub.err
}

type notification struct {
	message domain.Message
	userIDs []int
}

type notifierStub struct {
	sent []notification
}

func (stub *notifierStub) Notify(message domain.Message, userIDs ...int) {
	stub.sent = append(stub.sent, notification{message: message, userIDs: userIDs})
}

func TestDeliverPendingPushesFreshInboxNotifications(t *testing.T) {
	now := time.Date(2026, 12, 19, 10, 0, 0, 0, time.UTC)
	outbox := &outboxStub{items: []domain.InboxNotification{
		{ID: 1, UserID: 5, Type: "top_up", Title: "Top-up approved", Body: "100 credits added", CreatedAt: now.Add(-time.Minute)},
		{ID: 2, UserID: 6, Type: "top_up", Title: "Old", Body: "Old", CreatedAt: now.Add(-time.Hour)},
	}}
	notifier := &notifierStub{}
	delivery := NewInboxDelivery(outbox, notifier)
	delivery.now = func() time.Time { return now }

	sent, err := delivery.DeliverPending(context.Background())
	if err != nil || sent != 1 || outbox.limit != _inboxBatchSize {
		t.Fatalf("DeliverPending() = %d, %v (limit %d)", sent, err, outbox.limit)
	}
	if len(notifier.sent) != 1 {
		t.Fatalf("sent = %+v", notifier.sent)
	}
	got := notifier.sent[0]
	if got.userIDs[0] != 5 || got.message.Title != "Top-up approved" || got.message.Channel != domain.ChannelGeneral ||
		got.message.Tag != "inbox-1" || got.message.Data["type"] != "inbox" || got.message.Data["category"] != "top_up" {
		t.Fatalf("notification = %+v", got)
	}
}

func TestTimedOutRequestIsPushedAsATripUpdate(t *testing.T) {
	message := InboxMessage(domain.InboxNotification{ID: 9, UserID: 5, Type: "ride", Title: "Ride request timed out"})
	if message.Title != "Ride request timed out" || message.Channel != domain.ChannelRides ||
		message.TTL != _rideUpdateTTL || message.Data["type"] != "no_driver" {
		t.Fatalf("message = %+v", message)
	}
}

func TestDeliverPendingReportsClaimErrors(t *testing.T) {
	wantErr := errors.New("database down")
	_, err := NewInboxDelivery(&outboxStub{err: wantErr}, &notifierStub{}).DeliverPending(context.Background())
	if !errors.Is(err, wantErr) {
		t.Fatalf("DeliverPending() error = %v", err)
	}
}
