package app

import (
	"context"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/domain"
)

// ProfileStore isolates profile aggregate persistence from application use cases.
type ProfileStore interface {
	Get(ctx context.Context, userID int) (domain.Profile, error)
	Save(ctx context.Context, profile domain.Profile) (domain.Profile, error)
	Patch(ctx context.Context, userID int, patch domain.ProfilePatch) (domain.Profile, error)
	UpdateOnlineStatus(
		ctx context.Context,
		userID int,
		targetID int,
		isOnline bool,
	) (domain.Profile, error)
}

// AvatarStore keeps private avatar bytes behind the user boundary.
type AvatarStore interface {
	SaveAvatar(ctx context.Context, userID int, content []byte, contentType string) (domain.Profile, error)
	GetAvatar(ctx context.Context, userID int) (domain.Avatar, error)
}

// NotificationStore provides the notification read and mutation boundary.
type NotificationStore interface {
	MarkAllNotificationsRead(ctx context.Context, userID int) error
	MarkNotificationRead(ctx context.Context, userID, notificationID int) error
	UnreadNotificationCount(ctx context.Context, userID int) (int, error)
	Notifications(ctx context.Context, userID, limit, offset int) ([]domain.Notification, error)
	DeleteNotification(ctx context.Context, userID, notificationID int) error
}

// PresenceCacheNotifier synchronizes Redis hot-path presence when a driver toggles availability.
// DriverLocationRemover takes a driver off the live nearby-driver map.
type DriverLocationRemover interface {
	Remove(ctx context.Context, driverID string) error
}

type PresenceCacheNotifier interface {
	SetOnline(ctx context.Context, driverID int, isOnline bool)
}

type PresenceCacheNotifierFunc func(ctx context.Context, driverID int, isOnline bool)

func (fn PresenceCacheNotifierFunc) SetOnline(ctx context.Context, driverID int, isOnline bool) {
	fn(ctx, driverID, isOnline)
}
