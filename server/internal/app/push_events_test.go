package app

import (
	"context"
	"errors"
	"testing"
	"time"

	pushapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
	pushdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

type envelopePublisherStub struct {
	published []event.Envelope
	err       error
}

func (stub *envelopePublisherStub) Publish(_ context.Context, envelope event.Envelope) error {
	stub.published = append(stub.published, envelope)
	return stub.err
}

type pushNotifierStub struct {
	notified []int
}

func (stub *pushNotifierStub) Notify(_ pushdomain.Message, userIDs ...int) {
	stub.notified = append(stub.notified, userIDs...)
}

func (stub *pushNotifierStub) NotifyResolved(pushdomain.Message, pushapplication.RecipientResolver) {}

func (stub *pushNotifierStub) NotifyPrepared(pushapplication.MessagePreparer) {}

func TestPushingEventPublisherPushesEvenWhenRealtimeDeliveryFails(t *testing.T) {
	inner := &envelopePublisherStub{err: errors.New("redis unavailable")}
	notifier := &pushNotifierStub{}
	publisher := newPushingEventPublisher(
		inner,
		pushapplication.NewRealtimeNotifications(notifier, nil, pushapplication.RealtimeConfig{}, nil),
	)
	envelope, err := event.New(event.NewID(), event.RideOfferCreated, time.Now(), event.Scope{DriverID: "12"}, map[string]any{
		"session": map[string]any{"id": 4, "target_driver_id": 12},
	})
	if err != nil {
		t.Fatalf("event.New() error = %v", err)
	}
	if err := publisher.Publish(context.Background(), envelope); !errors.Is(err, inner.err) {
		t.Fatalf("Publish() error = %v", err)
	}
	if len(inner.published) != 1 || len(notifier.notified) != 1 || notifier.notified[0] != 12 {
		t.Fatalf("published = %d notified = %v", len(inner.published), notifier.notified)
	}
}
