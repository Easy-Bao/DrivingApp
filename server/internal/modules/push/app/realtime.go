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
	_inboxSaveTimeLimit   = 3 * time.Second
)

type ResolvingNotifier interface {
	Notifier
	NotifyResolved(message domain.Message, resolve RecipientResolver)
}

type PoolDriverDirectory interface {
	PoolDriverIDs(ctx context.Context, query domain.PoolQuery) ([]int, error)
}

// InboxWriter keeps a notification that is pushed separately, so the inbox
// delivery does not push it again.
type InboxWriter interface {
	SaveDelivered(ctx context.Context, notification domain.InboxNotification) error
}

type RealtimeConfig struct {
	MinDriverCredits int64
	SeatsPerDriver   int
}

type RealtimeNotifications struct {
	notifier ResolvingNotifier
	drivers  PoolDriverDirectory
	inbox    InboxWriter
	config   RealtimeConfig
	logger   *slog.Logger
	now      func() time.Time
}

func NewRealtimeNotifications(
	notifier ResolvingNotifier,
	drivers PoolDriverDirectory,
	inbox InboxWriter,
	config RealtimeConfig,
	logger *slog.Logger,
) *RealtimeNotifications {
	if logger == nil {
		logger = slog.Default()
	}
	return &RealtimeNotifications{
		notifier: notifier,
		drivers:  drivers,
		inbox:    inbox,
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

func (notifications *RealtimeNotifications) tellPassenger(message domain.Message, passengerID int) {
	if notifications.inbox != nil && passengerID > 0 {
		ctx, cancel := context.WithTimeout(context.Background(), _inboxSaveTimeLimit)
		defer cancel()
		if err := notifications.inbox.SaveDelivered(ctx, domain.InboxNotification{
			UserID: passengerID,
			Type:   _rideNotification,
			Title:  message.Title,
			Body:   message.Body,
		}); err != nil {
			notifications.logger.WarnContext(ctx, "save passenger notification failed", "error", err)
		}
	}
	notifications.notifier.Notify(message, passengerID)
}

type sessionPayload struct {
	ID             int       `json:"id"`
	PassengerID    int       `json:"passenger_id"`
	PickupName     string    `json:"pickup_name"`
	DropoffName    string    `json:"dropoff_name"`
	OfferedFare    int64     `json:"offered_fare"`
	PassengerCount int       `json:"passenger_count"`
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
		Title:   rideRequestTitle(session.OfferedFare),
		Body:    routeSummary(session.PickupName, session.DropoffName),
		Channel: domain.ChannelRides,
		Tag:     "ride-request-" + strconv.Itoa(session.ID),
		TTL:     notifications.requestTTL(session.ExpiresAt),
		Data: map[string]string{
			"type":       "ride_request",
			"session_id": strconv.Itoa(session.ID),
		},
	}
	if session.TargetDriverID != nil && *session.TargetDriverID > 0 {
		message.Body = joinSummary("Request for you", message.Body)
		notifications.notifier.Notify(message, *session.TargetDriverID)
		return
	}
	if !envelope.Scope.DriverPool || notifications.drivers == nil {
		return
	}
	query := domain.PoolQuery{
		OnlineSince:      notifications.now().Add(-_poolOnlineWindow),
		MinCreditBalance: notifications.config.MinDriverCredits,
		PassengerCount:   session.PassengerCount,
		SeatLimit:        notifications.config.SeatsPerDriver,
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

func rideRequestTitle(offeredFare int64) string {
	if offeredFare <= 0 {
		return "New ride request"
	}
	return "Passenger offered " + formatPeso(offeredFare)
}
