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
	Drivers(ctx context.Context, onlineSince time.Time, query domain.ListQuery, limit int) ([]domain.ManagedDriver, error)
	Riders(ctx context.Context, query domain.ListQuery, limit int) ([]domain.ManagedRider, error)
	Suspend(ctx context.Context, role domain.ManagedRole, userID, adminID int, reason string, at time.Time) error
	Reactivate(ctx context.Context, role domain.ManagedRole, userID int) error
}

type AccessRevoker interface {
	RevokeSubject(ctx context.Context, subject string) error
}

type UserService struct {
	store   UserStore
	revoker AccessRevoker
	logger  *slog.Logger
	now     func() time.Time
}

func NewUserService(store UserStore) *UserService {
	return &UserService{store: store, logger: slog.Default(), now: time.Now}
}

func (service *UserService) WithAccessRevoker(revoker AccessRevoker) *UserService {
	service.revoker = revoker
	return service
}

func (service *UserService) WithLogger(logger *slog.Logger) *UserService {
	if logger != nil {
		service.logger = logger
	}
	return service
}

func (service *UserService) WithClock(now func() time.Time) *UserService {
	service.now = now
	return service
}

func (service *UserService) log() *slog.Logger {
	if service != nil && service.logger != nil {
		return service.logger
	}
	return slog.Default()
}

func (service *UserService) Drivers(
	ctx context.Context,
	query domain.ListQuery,
) (domain.ListPage[domain.ManagedDriver], error) {
	if service == nil || service.store == nil {
		return domain.ListPage[domain.ManagedDriver]{}, fmt.Errorf("list drivers: %w", errStoreNotConfigured)
	}
	drivers, err := service.store.Drivers(ctx, service.now().Add(-onlineDriverWindow), query, UserListLimit+1)
	if err != nil {
		return domain.ListPage[domain.ManagedDriver]{}, fmt.Errorf("list drivers: %w", err)
	}
	return domain.NewListPage(drivers, UserListLimit, func(driver domain.ManagedDriver) domain.ListCursor {
		return domain.ListCursor{At: driver.JoinedAt, ID: int64(driver.ID)}
	}), nil
}

func (service *UserService) Riders(
	ctx context.Context,
	query domain.ListQuery,
) (domain.ListPage[domain.ManagedRider], error) {
	if service == nil || service.store == nil {
		return domain.ListPage[domain.ManagedRider]{}, fmt.Errorf("list riders: %w", errStoreNotConfigured)
	}
	riders, err := service.store.Riders(ctx, query, UserListLimit+1)
	if err != nil {
		return domain.ListPage[domain.ManagedRider]{}, fmt.Errorf("list riders: %w", err)
	}
	return domain.NewListPage(riders, UserListLimit, func(rider domain.ManagedRider) domain.ListCursor {
		return domain.ListCursor{At: rider.JoinedAt, ID: int64(rider.ID)}
	}), nil
}

func (service *UserService) Suspend(
	ctx context.Context,
	role domain.ManagedRole,
	userID int,
	adminID int,
	rawReason string,
) error {
	if service == nil || service.store == nil {
		return fmt.Errorf("suspend user: %w", errStoreNotConfigured)
	}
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
			service.log().WarnContext(ctx, "end access of suspended account failed", "user_id", userID, "error", err)
		}
	}
	return nil
}

func (service *UserService) Reactivate(ctx context.Context, role domain.ManagedRole, userID int) error {
	if service == nil || service.store == nil {
		return fmt.Errorf("reactivate user: %w", errStoreNotConfigured)
	}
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
