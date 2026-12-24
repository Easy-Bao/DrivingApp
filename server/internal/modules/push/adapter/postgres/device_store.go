package postgres

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Store struct {
	pool                       *pgxpool.Pool
	queries                    *databasepostgres.Queries
	allowUnverifiedTestDrivers bool
}

type StoreOption func(*Store)

func WithUnverifiedTestDrivers(allow bool) StoreOption {
	return func(store *Store) {
		store.allowUnverifiedTestDrivers = allow
	}
}

func NewStore(pool *pgxpool.Pool, options ...StoreOption) (*Store, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	store := &Store{pool: pool, queries: databasepostgres.New(pool)}
	for _, option := range options {
		if option != nil {
			option(store)
		}
	}
	return store, nil
}

func (store *Store) validate() error {
	if store == nil || store.pool == nil || store.queries == nil {
		return errors.New("postgresql push store is not initialized")
	}
	return nil
}

func (store *Store) SaveDevice(ctx context.Context, device domain.Device, keep int) error {
	if err := store.validate(); err != nil {
		return err
	}
	userID, err := pgutil.ToPositiveInt32(device.UserID, "user id")
	if err != nil {
		return err
	}
	dbKeep, err := pgutil.ToPositiveInt32(keep, "device limit")
	if err != nil {
		return err
	}
	return pgx.BeginFunc(ctx, store.pool, func(tx pgx.Tx) error {
		queries := store.queries.WithTx(tx)
		if err := queries.UpsertPushDevice(ctx, databasepostgres.UpsertPushDeviceParams{
			Token:    device.Token,
			UserID:   userID,
			Platform: string(device.Platform),
		}); err != nil {
			return fmt.Errorf("upsert push device: %w", err)
		}
		if err := queries.PruneUserPushDevices(ctx, databasepostgres.PruneUserPushDevicesParams{
			UserID: userID,
			Keep:   dbKeep,
		}); err != nil {
			return fmt.Errorf("prune push devices: %w", err)
		}
		return nil
	})
}

func (store *Store) RemoveDevice(ctx context.Context, userID int, token string) error {
	if err := store.validate(); err != nil {
		return err
	}
	dbUserID, err := pgutil.ToPositiveInt32(userID, "user id")
	if err != nil {
		return err
	}
	if err := store.queries.DeleteUserPushDevice(ctx, databasepostgres.DeleteUserPushDeviceParams{
		Token:  token,
		UserID: dbUserID,
	}); err != nil {
		return fmt.Errorf("delete push device: %w", err)
	}
	return nil
}

func (store *Store) Devices(ctx context.Context, userIDs []int) ([]domain.Device, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbUserIDs, err := pgutil.ToPositiveInt32s(userIDs, "user id")
	if err != nil {
		return nil, err
	}
	rows, err := store.queries.ListUserPushDevices(ctx, dbUserIDs)
	if err != nil {
		return nil, fmt.Errorf("list push devices: %w", err)
	}
	devices := make([]domain.Device, 0, len(rows))
	for _, row := range rows {
		devices = append(devices, domain.Device{
			UserID:   int(row.UserID),
			Token:    row.Token,
			Platform: domain.Platform(row.Platform),
		})
	}
	return devices, nil
}

func (store *Store) ForgetToken(ctx context.Context, token string) error {
	if err := store.validate(); err != nil {
		return err
	}
	if err := store.queries.DeletePushDevice(ctx, token); err != nil {
		return fmt.Errorf("delete push device token: %w", err)
	}
	return nil
}

func (store *Store) ClaimUnpushedNotifications(ctx context.Context, limit int) ([]domain.InboxNotification, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToPositiveInt32(limit, "limit")
	if err != nil {
		return nil, err
	}
	rows, err := store.queries.ClaimUnpushedNotifications(ctx, dbLimit)
	if err != nil {
		return nil, fmt.Errorf("claim unpushed notifications: %w", err)
	}
	notifications := make([]domain.InboxNotification, 0, len(rows))
	for _, row := range rows {
		notifications = append(notifications, domain.InboxNotification{
			ID:        int(row.ID),
			UserID:    int(row.UserID),
			Type:      row.Type,
			Title:     row.Title,
			Body:      row.Body,
			CreatedAt: row.CreatedAt.Time,
		})
	}
	return notifications, nil
}

func (store *Store) SaveDelivered(ctx context.Context, notification domain.InboxNotification) error {
	if err := store.validate(); err != nil {
		return err
	}
	userID, err := pgutil.ToPositiveInt32(notification.UserID, "user id")
	if err != nil {
		return err
	}
	if err := store.queries.CreateDeliveredNotification(ctx, databasepostgres.CreateDeliveredNotificationParams{
		UserID: userID,
		Type:   notification.Type,
		Title:  notification.Title,
		Body:   notification.Body,
	}); err != nil {
		return fmt.Errorf("save delivered notification: %w", err)
	}
	return nil
}

func (store *Store) PoolDriverIDs(ctx context.Context, query domain.PoolQuery) ([]int, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	limit, err := pgutil.ToPositiveInt32(query.Limit, "limit")
	if err != nil {
		return nil, err
	}
	excludeDriverID, err := pgutil.ToNonNegativeInt32(query.ExcludeDriverID, "excluded driver id")
	if err != nil {
		return nil, err
	}
	rows, err := store.queries.ListPushPoolDriverIDs(ctx, databasepostgres.ListPushPoolDriverIDsParams{
		AllowUnverifiedTestDrivers: store.allowUnverifiedTestDrivers,
		OnlineCutoff:               pgutil.ToTimestamptz(query.OnlineSince.UTC()),
		ExcludeDriverID:            excludeDriverID,
		MinCreditBalance:           query.MinCreditBalance,
		PassengerCount:             int64(max(query.PassengerCount, 1)),
		SeatLimit:                  int64(query.SeatLimit),
		Limit:                      limit,
	})
	if err != nil {
		return nil, fmt.Errorf("list pool drivers for push: %w", err)
	}
	ids := make([]int, 0, len(rows))
	for _, id := range rows {
		ids = append(ids, int(id))
	}
	return ids, nil
}
