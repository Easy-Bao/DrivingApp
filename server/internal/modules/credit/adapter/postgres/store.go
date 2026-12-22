package postgres

import (
	"context"
	"errors"
	"fmt"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Store struct {
	pool    *pgxpool.Pool
	queries *databasepostgres.Queries
}

var _ creditapp.Store = (*Store)(nil)

func NewStore(pool *pgxpool.Pool) (*Store, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	return &Store{pool: pool, queries: databasepostgres.New(pool)}, nil
}

func (store *Store) validate() error {
	if store == nil || store.pool == nil || store.queries == nil {
		return errors.New("postgresql credit store is not initialized")
	}
	return nil
}

func (store *Store) Balance(ctx context.Context, driverID int) (int64, error) {
	if err := store.validate(); err != nil {
		return 0, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return 0, err
	}
	balance, err := store.queries.GetDriverCreditBalance(ctx, dbDriverID)
	if err != nil {
		return 0, fmt.Errorf("read driver credit balance: %w", err)
	}
	return balance, nil
}

// HistorySnapshot returns the balance and first ledger page from the same database snapshot.
func (store *Store) HistorySnapshot(ctx context.Context, driverID int, limit int) (int64, []domain.Entry, error) {
	if err := store.validate(); err != nil {
		return 0, nil, err
	}
	tx, err := store.pool.BeginTx(ctx, pgx.TxOptions{IsoLevel: pgx.RepeatableRead, AccessMode: pgx.ReadOnly})
	if err != nil {
		return 0, nil, fmt.Errorf("begin credit history snapshot: %w", err)
	}
	defer platformdatabase.Rollback(ctx, tx)
	snapshot := &Store{pool: store.pool, queries: store.queries.WithTx(tx)}
	balance, err := snapshot.Balance(ctx, driverID)
	if err != nil {
		return 0, nil, err
	}
	entries, err := snapshot.Entries(ctx, driverID, 0, limit)
	if err != nil {
		return 0, nil, err
	}
	if err := tx.Commit(ctx); err != nil {
		return 0, nil, fmt.Errorf("finish credit history snapshot: %w", err)
	}
	return balance, entries, nil
}

func (store *Store) Entries(ctx context.Context, driverID int, beforeID int64, limit int) ([]domain.Entry, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToPositiveInt32(limit, "limit")
	if err != nil {
		return nil, err
	}
	rows, err := store.queries.ListDriverCreditEntries(ctx, databasepostgres.ListDriverCreditEntriesParams{
		DriverID: dbDriverID,
		BeforeID: pgutil.OptionalInt8(beforeID),
		RowLimit: dbLimit,
	})
	if err != nil {
		return nil, fmt.Errorf("list driver credit entries: %w", err)
	}
	entries := make([]domain.Entry, 0, len(rows))
	for _, row := range rows {
		entry := entryFromRecord(databasepostgres.DriverCreditEntry{
			ID:             row.ID,
			DriverID:       row.DriverID,
			Kind:           row.Kind,
			Amount:         row.Amount,
			BalanceAfter:   row.BalanceAfter,
			RideID:         row.RideID,
			TopUpID:        row.TopUpID,
			IdempotencyKey: row.IdempotencyKey,
			CreatedAt:      row.CreatedAt,
		})
		entry.BookingReference = row.BookingReference
		entry.TopUpReference = row.TopUpReference
		entries = append(entries, entry)
	}
	return entries, nil
}
