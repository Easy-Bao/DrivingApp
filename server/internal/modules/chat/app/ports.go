package app

import (
	"context"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const _completedContactWindow = 24 * time.Hour

type RideAssignment struct {
	RideID      string
	DriverID    string
	PassengerID string
	Status      string
	ContactOpen bool
	CompletedAt *time.Time
}

func (value RideAssignment) InProgress() bool {
	switch value.Status {
	case "requested", "assigned", "accepted", "arrived", "in_transit":
		return true
	default:
		return false
	}
}

func (value RideAssignment) AllowsCommunication() bool {
	switch value.Status {
	case "assigned", "accepted", "arrived", "in_transit":
		return true
	case "completed":
		if value.CompletedAt != nil {
			age := time.Since(*value.CompletedAt)
			return age >= 0 && age <= _completedContactWindow
		}
		return value.ContactOpen
	default:
		return false
	}
}

type RideAssignmentLookup interface {
	ForRide(ctx context.Context, rideID string) (RideAssignment, bool, error)
}

type RideAssignmentLookupFunc func(ctx context.Context, rideID string) (RideAssignment, bool, error)

func (fn RideAssignmentLookupFunc) ForRide(ctx context.Context, rideID string) (RideAssignment, bool, error) {
	return fn(ctx, rideID)
}

type ImageStore interface {
	Store(ctx context.Context, content []byte) (string, error)
	Read(ctx context.Context, key string, maxBytes int64) ([]byte, error)
	Delete(ctx context.Context, key string) error
}

type RoomStore interface {
	MarkRead(ctx context.Context, roomID, userID, through string) error
	CreateRoom(ctx context.Context, roomID, passengerID, driverID string) error
	Append(ctx context.Context, message domain.Message) error
	AppendWithParticipants(ctx context.Context, message domain.Message) (passengerID, driverID string, err error)
	Messages(ctx context.Context, roomID string) ([]domain.Message, error)
	FindMessage(ctx context.Context, roomID, messageID string) (domain.Message, bool, error)
	Resolve(ctx context.Context, roomID string) error
	RoomParticipants(ctx context.Context, roomID string) (passengerID, driverID string, err error)
	IsMember(ctx context.Context, roomID, userID string) (bool, error)
	IsLocked(ctx context.Context, roomID string) (bool, error)
}

// MessagePager is implemented by stores that can read one page of history
// without loading the whole room.
type MessagePager interface {
	MessagesBefore(ctx context.Context, roomID, beforeID string, limit int) ([]domain.Message, error)
}

// UnreadCounter is implemented by stores that can count unread messages
// without loading their bodies. Only messages created after both the reader's
// receipt and after count; a zero after adds no bound.
type UnreadCounter interface {
	UnreadSummary(ctx context.Context, roomID, readerID string, after time.Time) (domain.UnreadSummary, error)
}

type EventPublisher interface {
	Publish(ctx context.Context, envelope event.Envelope) error
}
