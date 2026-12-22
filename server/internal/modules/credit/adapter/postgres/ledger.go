package postgres

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

// ApplyEntry requires transaction-bound queries so the balance lock covers the ledger write.
func ApplyEntry(
	ctx context.Context,
	queries *databasepostgres.Queries,
	entry domain.Entry,
) (domain.Entry, error) {
	if queries == nil {
		return domain.Entry{}, errors.New("credit ledger queries are required")
	}
	if err := entry.Validate(); err != nil {
		return domain.Entry{}, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(entry.DriverID, "driver id")
	if err != nil {
		return domain.Entry{}, err
	}
	dbRideID := pgtype.Int4{}
	if entry.RideID != nil {
		value, err := pgutil.ToPositiveInt32(*entry.RideID, "ride id")
		if err != nil {
			return domain.Entry{}, err
		}
		dbRideID = pgtype.Int4{Int32: value, Valid: true}
	}
	dbTopUpID := pgtype.Int8{}
	if entry.TopUpID != nil {
		dbTopUpID = pgtype.Int8{Int64: *entry.TopUpID, Valid: true}
	}

	if err := queries.EnsureDriverCreditAccount(ctx, dbDriverID); err != nil {
		return domain.Entry{}, fmt.Errorf("ensure driver credit account: %w", err)
	}
	balance, err := queries.LockDriverCreditBalance(ctx, dbDriverID)
	if err != nil {
		return domain.Entry{}, fmt.Errorf("lock driver credit balance: %w", err)
	}
	existing, err := queries.GetDriverCreditEntryByKey(ctx, entry.IdempotencyKey)
	switch {
	case err == nil:
		recorded := entryFromRecord(existing)
		if !recorded.SameAs(entry) {
			return domain.Entry{}, domain.ErrEntryConflict
		}
		return recorded, nil
	case !errors.Is(err, pgx.ErrNoRows):
		return domain.Entry{}, fmt.Errorf("find driver credit entry: %w", err)
	}

	next, err := domain.NextBalance(balance, entry)
	if err != nil {
		return domain.Entry{}, err
	}
	if err := queries.SetDriverCreditBalance(ctx, databasepostgres.SetDriverCreditBalanceParams{
		Balance:  next,
		DriverID: dbDriverID,
	}); err != nil {
		return domain.Entry{}, fmt.Errorf("update driver credit balance: %w", err)
	}
	created, err := queries.CreateDriverCreditEntry(ctx, databasepostgres.CreateDriverCreditEntryParams{
		DriverID:       dbDriverID,
		Kind:           string(entry.Kind),
		Amount:         entry.Amount,
		BalanceAfter:   next,
		RideID:         dbRideID,
		TopUpID:        dbTopUpID,
		IdempotencyKey: entry.IdempotencyKey,
	})
	if err != nil {
		return domain.Entry{}, fmt.Errorf("record driver credit entry: %w", err)
	}
	return entryFromRecord(created), nil
}

func RequireBookingBalance(ctx context.Context, queries *databasepostgres.Queries, driverID int) error {
	if queries == nil {
		return errors.New("credit ledger queries are required")
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return err
	}
	balance, err := queries.GetDriverCreditBalance(ctx, dbDriverID)
	if err != nil {
		return fmt.Errorf("read driver credit balance: %w", err)
	}
	if !domain.CanTakeBookings(balance) {
		return domain.ErrInsufficientCredits
	}
	return nil
}

func entryFromRecord(record databasepostgres.DriverCreditEntry) domain.Entry {
	entry := domain.Entry{
		ID:             record.ID,
		DriverID:       int(record.DriverID),
		Kind:           domain.EntryKind(record.Kind),
		Amount:         record.Amount,
		BalanceAfter:   record.BalanceAfter,
		IdempotencyKey: record.IdempotencyKey,
	}
	if record.RideID.Valid {
		rideID := int(record.RideID.Int32)
		entry.RideID = &rideID
	}
	if record.TopUpID.Valid {
		topUpID := record.TopUpID.Int64
		entry.TopUpID = &topUpID
	}
	if record.CreatedAt.Valid {
		entry.CreatedAt = record.CreatedAt.Time
	}
	return entry
}
