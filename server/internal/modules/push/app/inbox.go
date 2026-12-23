package app

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

const (
	_inboxBatchSize = 100
	_inboxMaxAge    = 15 * time.Minute
	_inboxTTL       = 24 * time.Hour

	_rideNotification = "ride"
)

type InboxOutbox interface {
	ClaimUnpushedNotifications(ctx context.Context, limit int) ([]domain.InboxNotification, error)
}

type Notifier interface {
	Notify(message domain.Message, userIDs ...int)
}

type InboxDelivery struct {
	outbox   InboxOutbox
	notifier Notifier
	now      func() time.Time
}

func NewInboxDelivery(outbox InboxOutbox, notifier Notifier) *InboxDelivery {
	return &InboxDelivery{outbox: outbox, notifier: notifier, now: time.Now}
}

// DeliverPending claims a batch, skips stale entries, and counts notifications
// handed to the notifier, not pushes confirmed by a device.
func (delivery *InboxDelivery) DeliverPending(ctx context.Context) (int64, error) {
	if delivery == nil || delivery.outbox == nil || delivery.notifier == nil {
		return 0, errors.New("inbox push delivery is not configured")
	}
	notifications, err := delivery.outbox.ClaimUnpushedNotifications(ctx, _inboxBatchSize)
	if err != nil {
		return 0, fmt.Errorf("claim inbox notifications for push: %w", err)
	}
	cutoff := delivery.now().Add(-_inboxMaxAge)
	var sent int64
	for _, notification := range notifications {
		if notification.CreatedAt.Before(cutoff) {
			continue
		}
		delivery.notifier.Notify(InboxMessage(notification), notification.UserID)
		sent++
	}
	return sent, nil
}

func InboxMessage(notification domain.InboxNotification) domain.Message {
	if notification.Type == _rideNotification {
		return domain.Message{
			Title:   notification.Title,
			Body:    notification.Body,
			Channel: domain.ChannelRides,
			Tag:     "inbox-" + strconv.Itoa(notification.ID),
			TTL:     _rideUpdateTTL,
			Data:    map[string]string{"type": "no_driver"},
		}
	}
	return domain.Message{
		Title:   notification.Title,
		Body:    notification.Body,
		Channel: domain.ChannelGeneral,
		Tag:     "inbox-" + strconv.Itoa(notification.ID),
		TTL:     _inboxTTL,
		Data: map[string]string{
			"type":            "inbox",
			"category":        notification.Type,
			"notification_id": strconv.Itoa(notification.ID),
		},
	}
}
