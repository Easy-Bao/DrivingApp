package app

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/domain"
)

type ContentTypeDetector func([]byte) string

type ProfileServiceOption func(*ProfileService)

type ProfileServiceDependencies struct {
	Repository    ProfileStore
	Avatars       AvatarStore
	Notifications NotificationStore
	PresenceCache PresenceCacheNotifier
	Locations     DriverLocationRemover
}

func WithContentTypeDetector(detector ContentTypeDetector) ProfileServiceOption {
	return func(service *ProfileService) {
		if service != nil {
			service.detectContentType = detector
		}
	}
}

type ProfileService struct {
	repository        ProfileStore
	avatars           AvatarStore
	notifications     NotificationStore
	presenceCache     PresenceCacheNotifier
	locations         DriverLocationRemover
	detectContentType ContentTypeDetector
}

const locationRemovalTimeout = 2 * time.Second

var (
	ErrProfileUnavailable      = errors.New("profile persistence is unavailable")
	ErrNotificationUnavailable = errors.New("notification persistence is unavailable")
)

func NewProfileService(
	dependencies ProfileServiceDependencies,
	options ...ProfileServiceOption,
) *ProfileService {
	service := &ProfileService{
		repository:    dependencies.Repository,
		avatars:       dependencies.Avatars,
		notifications: dependencies.Notifications,
		presenceCache: dependencies.PresenceCache,
		locations:     dependencies.Locations,
	}
	for _, option := range options {
		if option != nil {
			option(service)
		}
	}
	return service
}
func (service *ProfileService) Get(ctx context.Context, userID int) (domain.Profile, error) {
	if service == nil || service.repository == nil {
		return domain.Profile{}, ErrProfileUnavailable
	}
	profile, err := service.repository.Get(ctx, userID)
	if err != nil {
		return domain.Profile{}, fmt.Errorf("load profile: %w", err)
	}
	return profile, nil
}
func (service *ProfileService) Update(ctx context.Context, profile domain.Profile) (domain.Profile, error) {
	if service == nil || service.repository == nil {
		return domain.Profile{}, ErrProfileUnavailable
	}
	updated, err := service.repository.Save(ctx, profile)
	if err != nil {
		return domain.Profile{}, fmt.Errorf("save profile: %w", err)
	}
	return updated, nil
}

func (service *ProfileService) Patch(ctx context.Context, userID int, patch domain.ProfilePatch) (domain.Profile, error) {
	if service == nil || service.repository == nil {
		return domain.Profile{}, ErrProfileUnavailable
	}
	updated, err := service.repository.Patch(ctx, userID, patch)
	if err != nil {
		return domain.Profile{}, fmt.Errorf("patch profile: %w", err)
	}
	return updated, nil
}

func (service *ProfileService) UpdateOnlineStatus(
	ctx context.Context,
	userID int,
	targetID int,
	isOnline bool,
) (domain.Profile, error) {
	if service == nil || service.repository == nil {
		return domain.Profile{}, ErrProfileUnavailable
	}
	updated, err := service.repository.UpdateOnlineStatus(
		ctx,
		userID,
		targetID,
		isOnline,
	)
	if err != nil {
		return domain.Profile{}, fmt.Errorf("update online status: %w", err)
	}
	if service.presenceCache != nil {
		cacheDriverID := updated.UserID
		if cacheDriverID <= 0 {
			cacheDriverID = userID
		}
		service.presenceCache.SetOnline(ctx, cacheDriverID, updated.IsOnline)
	}
	if !updated.IsOnline && service.locations != nil {
		service.removeDriverLocation(ctx, updated.UserID, userID)
	}
	return updated, nil
}

func (service *ProfileService) TakeDriversWithoutDocumentsOffline(ctx context.Context) (int64, error) {
	if service == nil || service.repository == nil {
		return 0, ErrProfileUnavailable
	}
	driverIDs, err := service.repository.TakeDriversWithoutDocumentsOffline(ctx)
	if err != nil {
		return 0, fmt.Errorf("take drivers without documents offline: %w", err)
	}
	for _, driverID := range driverIDs {
		if service.presenceCache != nil {
			service.presenceCache.SetOnline(ctx, driverID, false)
		}
		if service.locations != nil {
			service.removeDriverLocation(ctx, driverID, driverID)
		}
	}
	return int64(len(driverIDs)), nil
}

func (service *ProfileService) removeDriverLocation(ctx context.Context, driverID, fallbackID int) {
	if driverID <= 0 {
		driverID = fallbackID
	}
	if driverID <= 0 {
		return
	}
	baseCtx := ctx
	if baseCtx == nil {
		baseCtx = context.Background()
	}
	removeCtx, cancel := context.WithTimeout(context.WithoutCancel(baseCtx), locationRemovalTimeout)
	defer cancel()
	if err := service.locations.Remove(removeCtx, strconv.Itoa(driverID)); err != nil {
		slog.Default().WarnContext(ctx, "remove offline driver from nearby map failed", "error", err)
	}
}

func (service *ProfileService) MaxAvatarBytes() int64 {
	return domain.MaxAvatarBytes
}

func (service *ProfileService) SaveAvatar(ctx context.Context, userID int, content []byte) (domain.Profile, error) {
	if service == nil || service.detectContentType == nil || service.avatars == nil {
		return domain.Profile{}, domain.ErrAvatarStorageUnavailable
	}
	invalidUserID := userID <= 0
	invalidSize := len(content) == 0 || int64(len(content)) > domain.MaxAvatarBytes
	if invalidUserID || invalidSize {
		return domain.Profile{}, domain.ErrInvalidAvatar
	}
	contentType := service.detectContentType(content)
	if contentType != "image/jpeg" && contentType != "image/png" {
		return domain.Profile{}, domain.ErrInvalidAvatar
	}
	profile, err := service.avatars.SaveAvatar(ctx, userID, content, contentType)
	if err != nil {
		return domain.Profile{}, fmt.Errorf("save profile avatar: %w", err)
	}
	return profile, nil
}

func (service *ProfileService) Avatar(ctx context.Context, userID int) (domain.Avatar, error) {
	if userID <= 0 {
		return domain.Avatar{}, domain.ErrAvatarNotFound
	}
	if service == nil || service.avatars == nil {
		return domain.Avatar{}, domain.ErrAvatarStorageUnavailable
	}
	avatar, err := service.avatars.GetAvatar(ctx, userID)
	if err != nil {
		return domain.Avatar{}, fmt.Errorf("load profile avatar: %w", err)
	}
	return avatar, nil
}

func (service *ProfileService) Notifications(
	ctx context.Context,
	userID int,
	limit int,
	offset int,
) ([]domain.Notification, error) {
	if service == nil || service.notifications == nil {
		return nil, ErrNotificationUnavailable
	}
	if userID <= 0 {
		return nil, errors.New("notification user id is invalid")
	}
	invalidLimit := limit <= 0 || limit > 100
	invalidOffset := offset < 0 || offset > 1_000_000
	if invalidLimit || invalidOffset {
		return nil, errors.New("notification pagination is invalid")
	}
	items, err := service.notifications.Notifications(ctx, userID, limit, offset)
	if err != nil {
		return nil, fmt.Errorf("load notifications: %w", err)
	}
	return slices.Clone(items), nil
}

func (service *ProfileService) DeleteNotification(
	ctx context.Context,
	userID int,
	notificationID int,
) error {
	if service == nil || service.notifications == nil {
		return ErrNotificationUnavailable
	}
	if userID <= 0 || notificationID <= 0 {
		return errors.New("notification identity is invalid")
	}
	if err := service.notifications.DeleteNotification(ctx, userID, notificationID); err != nil {
		return fmt.Errorf("delete notification: %w", err)
	}
	return nil
}

func (service *ProfileService) MarkNotificationRead(ctx context.Context, userID, notificationID int) error {
	if service == nil || service.notifications == nil {
		return ErrNotificationUnavailable
	}
	if userID <= 0 || notificationID <= 0 {
		return errors.New("notification identity is invalid")
	}
	if err := service.notifications.MarkNotificationRead(ctx, userID, notificationID); err != nil {
		return fmt.Errorf("mark notification read: %w", err)
	}
	return nil
}

func (service *ProfileService) UnreadNotificationCount(ctx context.Context, userID int) (int, error) {
	if service == nil || service.notifications == nil {
		return 0, ErrNotificationUnavailable
	}
	if userID <= 0 {
		return 0, errors.New("notification user id is invalid")
	}
	count, err := service.notifications.UnreadNotificationCount(ctx, userID)
	if err != nil {
		return 0, fmt.Errorf("count unread notifications: %w", err)
	}
	return count, nil
}

func (service *ProfileService) MarkAllNotificationsRead(ctx context.Context, userID int) error {
	if service == nil || service.notifications == nil {
		return ErrNotificationUnavailable
	}
	if userID <= 0 {
		return errors.New("notification user id is invalid")
	}
	if err := service.notifications.MarkAllNotificationsRead(ctx, userID); err != nil {
		return fmt.Errorf("mark all notifications read: %w", err)
	}
	return nil
}
