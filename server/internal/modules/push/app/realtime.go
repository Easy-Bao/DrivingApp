package app

import (
	"context"
	"encoding/json"
	"log/slog"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const (
	_poolOnlineWindow     = 30 * time.Minute
	_poolDriverLimit      = 500
	_defaultRequestTTL    = 30 * time.Second
	_minimumRequestTTL    = 5 * time.Second
	_poolResolveTimeLimit = 5 * time.Second
)

type ResolvingNotifier interface {
	Notifier
	NotifyResolved(message domain.Message, resolve RecipientResolver)
	NotifyPrepared(prepare MessagePreparer)
}

type PoolDriverDirectory interface {
	PoolDriverIDs(ctx context.Context, query domain.PoolQuery) ([]int, error)
}

type SenderDirectory interface {
	SenderName(ctx context.Context, userID int) (string, error)
}

type RealtimeConfig struct {
	MinDriverCredits int64
}

type RealtimeNotifications struct {
	notifier ResolvingNotifier
	drivers  PoolDriverDirectory
	senders  SenderDirectory
	config   RealtimeConfig
	logger   *slog.Logger
	now      func() time.Time
}

type RealtimeDirectory interface {
	PoolDriverDirectory
	SenderDirectory
}

func NewRealtimeNotifications(
	notifier ResolvingNotifier,
	directory RealtimeDirectory,
	config RealtimeConfig,
	logger *slog.Logger,
) *RealtimeNotifications {
	if logger == nil {
		logger = slog.Default()
	}
	return &RealtimeNotifications{
		notifier: notifier,
		drivers:  directory,
		senders:  directory,
		config:   config,
		logger:   logger,
		now:      time.Now,
	}
}

func (notifications *RealtimeNotifications) Handle(envelope event.Envelope) {
	if notifications == nil || notifications.notifier == nil {
		return
	}
	switch envelope.Type {
	case event.RideOfferCreated:
		notifications.rideRequest(envelope)
	case event.RideOfferUpdated:
		notifications.offerUpdate(envelope)
	case event.RideMatched:
		notifications.rideMatched(envelope)
	case event.RideStatusChanged:
		notifications.rideStatus(envelope)
	case event.ChatMessageCreated:
		notifications.chatMessage(envelope)
	}
}

type sessionPayload struct {
	ID             int       `json:"id"`
	PassengerID    int       `json:"passenger_id"`
	PickupName     string    `json:"pickup_name"`
	DropoffName    string    `json:"dropoff_name"`
	OfferedFare    int64     `json:"offered_fare"`
	Status         string    `json:"status"`
	TargetDriverID *int      `json:"target_driver_id"`
	ExpiresAt      time.Time `json:"expires_at"`
}

type sessionEnvelope struct {
	Session *sessionPayload `json:"session"`
}

func (notifications *RealtimeNotifications) rideRequest(envelope event.Envelope) {
	var payload sessionEnvelope
	if err := json.Unmarshal(envelope.Payload, &payload); err != nil || payload.Session == nil || payload.Session.ID <= 0 {
		return
	}
	session := payload.Session
	message := domain.Message{
		Title:   "New ride request",
		Body:    joinSummary(routeSummary(session.PickupName, session.DropoffName), farePart(session.OfferedFare)),
		Channel: domain.ChannelRides,
		Tag:     "ride-request-" + strconv.Itoa(session.ID),
		TTL:     notifications.requestTTL(session.ExpiresAt),
		Data: map[string]string{
			"type":       "ride_request",
			"session_id": strconv.Itoa(session.ID),
		},
	}
	if session.TargetDriverID != nil && *session.TargetDriverID > 0 {
		message.Title = "Ride request for you"
		notifications.notifier.Notify(message, *session.TargetDriverID)
		return
	}
	if !envelope.Scope.DriverPool || notifications.drivers == nil {
		return
	}
	query := domain.PoolQuery{
		OnlineSince:      notifications.now().Add(-_poolOnlineWindow),
		MinCreditBalance: notifications.config.MinDriverCredits,
		Limit:            _poolDriverLimit,
	}
	notifications.notifier.NotifyResolved(message, func(ctx context.Context) ([]int, error) {
		resolveCtx, cancel := context.WithTimeout(ctx, _poolResolveTimeLimit)
		defer cancel()
		return notifications.drivers.PoolDriverIDs(resolveCtx, query)
	})
}

func (notifications *RealtimeNotifications) requestTTL(expiresAt time.Time) time.Duration {
	if expiresAt.IsZero() {
		return _defaultRequestTTL
	}
	return max(expiresAt.Sub(notifications.now()), _minimumRequestTTL)
}

func farePart(centavos int64) string {
	if centavos <= 0 {
		return ""
	}
	return formatPeso(centavos)
}
