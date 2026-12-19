package app

import (
	"context"

	pushapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

type envelopePublisher interface {
	Publish(context.Context, event.Envelope) error
}

type pushingEventPublisher struct {
	publisher     envelopePublisher
	notifications *pushapplication.RealtimeNotifications
}

func newPushingEventPublisher(
	publisher envelopePublisher,
	notifications *pushapplication.RealtimeNotifications,
) *pushingEventPublisher {
	return &pushingEventPublisher{publisher: publisher, notifications: notifications}
}

func (publisher *pushingEventPublisher) Publish(ctx context.Context, envelope event.Envelope) error {
	err := publisher.publisher.Publish(ctx, envelope)
	publisher.notifications.Handle(envelope)
	return err
}
