package app

import (
	"context"
	"fmt"
	"log/slog"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const UserListLimit = 200

type UserStore interface {
	Drivers(ctx context.Context, onlineSince time.Time, limit int) ([]domain.ManagedDriver, error)
	Riders(ctx context.Context, limit int) ([]domain.ManagedRider, error)
	Suspend(ctx context.Context, role domain.ManagedRole, userID, adminID int, reason string, at time.Time) error
	Reactivate(ctx context.Context, role domain.ManagedRole, userID int) error
}

type AccessRevoker interface {
	RevokeSubject(ctx context.Context, subject string) error
}

type UserService struct {
	store   UserStore
	revoker AccessRevoker
	now     func() time.Time
}

func NewUserService(store UserStore) *UserService {
	return &UserService{store: store, now: time.Now}
}

func (service *UserService) WithAccessRevoker(revoker AccessRevoker) *UserService {
	service.revoker = revoker
	return service
}

func (service *UserService) WithClock(now func() time.Time) *UserService {
	service.now = now
	return service
}

func capList[T any](items []T) ([]T, bool) {
	if len(items) > UserListLimit {
		return items[:UserListLimit], true
	}
	return items, false
}

func (service *UserService) Drivers(ctx context.Context) ([]domain.ManagedDriver, bool, error) {
	drivers, err := service.store.Drivers(ctx, service.now().Add(-onlineDriverWindow), UserListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list drivers: %w", err)
	}
	items, more := capList(drivers)
	return items, more, nil
}

func (service *UserService) Riders(ctx context.Context) ([]domain.ManagedRider, bool, error) {
	riders, err := service.store.Riders(ctx, UserListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list riders: %w", err)
	}
	items, more := capList(riders)
	return items, more, nil
}

func (service *UserService) Suspend(
	ctx context.Context,
	role domain.ManagedRole,
	userID int,
	adminID int,
	rawReason string,
) error {
	if !role.Valid() {
		return domain.ErrUnsupportedManagedAccount
	}
	if userID <= 0 {
		return domain.ErrUserNotFound
	}
	if role == domain.ManagedAdminRole && userID == adminID {
		return domain.ErrCannotSuspendSelf
	}
	reason, err := domain.NewSuspensionReason(rawReason)
	if err != nil {
		return err
	}
	if err := service.store.Suspend(ctx, role, userID, adminID, reason, service.now().UTC()); err != nil {
		return fmt.Errorf("suspend user: %w", err)
	}
	if service.revoker != nil {
		if err := service.revoker.RevokeSubject(ctx, strconv.Itoa(userID)); err != nil {
			slog.WarnContext(ctx, "end access of suspended account failed", "user_id", userID, "error", err)
		}
	}
	return nil
}

func (service *UserService) Reactivate(ctx context.Context, role domain.ManagedRole, userID int) error {
	if !role.Valid() {
		return domain.ErrUnsupportedManagedAccount
	}
	if userID <= 0 {
		return domain.ErrUserNotFound
	}
	if err := service.store.Reactivate(ctx, role, userID); err != nil {
		return fmt.Errorf("reactivate user: %w", err)
	}
	return nil
}
