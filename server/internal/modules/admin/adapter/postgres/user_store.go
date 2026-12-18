package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.UserStore = (*StatsReader)(nil)

func standing(status, reason string, suspendedAt pgtype.Timestamptz) domain.AccountStanding {
	return domain.AccountStanding{
		Status:           status,
		SuspensionReason: reason,
		SuspendedAt:      optionalTime(suspendedAt),
	}
}

func (reader *StatsReader) Drivers(
	ctx context.Context,
	onlineSince time.Time,
	query domain.ListQuery,
	limit int,
) ([]domain.ManagedDriver, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminDrivers(ctx, databasepostgres.ListAdminDriversParams{
		OnlineSince: pgtype.Timestamptz{Time: onlineSince, Valid: true},
		CursorAt:    cursorAt,
		CursorID:    cursorID,
		Search:      query.SearchPattern(),
		SearchID:    query.SearchRecordID(),
		RowLimit:    clampRowLimit(limit, adminapp.UserListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read drivers: %w", err)
	}
	drivers := make([]domain.ManagedDriver, 0, len(rows))
	for _, row := range rows {
		drivers = append(drivers, domain.ManagedDriver{
			ID:             int(row.ID),
			Name:           row.Name,
			Email:          row.Email,
			Phone:          row.Phone,
			Verified:       row.IsVerified,
			Standing:       standing(row.AccountStatus, row.SuspensionReason, row.SuspendedAt),
			JoinedAt:       row.CreatedAt.Time,
			VehicleType:    row.VehicleType,
			PlateNumber:    row.PlateNumber,
			Rating:         row.Rating,
			RatingCount:    row.RatingCount,
			Online:         row.Online,
			WalletBalance:  row.WalletBalance,
			CompletedTrips: row.CompletedTrips,
		})
	}
	return drivers, nil
}

func (reader *StatsReader) Riders(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.ManagedRider, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminRiders(ctx, databasepostgres.ListAdminRidersParams{
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.UserListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read riders: %w", err)
	}
	riders := make([]domain.ManagedRider, 0, len(rows))
	for _, row := range rows {
		riders = append(riders, domain.ManagedRider{
			ID:             int(row.ID),
			Name:           row.Name,
			Email:          row.Email,
			Phone:          row.Phone,
			Standing:       standing(row.AccountStatus, row.SuspensionReason, row.SuspendedAt),
			JoinedAt:       row.CreatedAt.Time,
			CompletedTrips: row.CompletedTrips,
			CancelledTrips: row.CancelledTrips,
			SpendAmount:    row.SpendAmount,
			Rating:         row.Rating,
			RatingCount:    row.RatingCount,
		})
	}
	return riders, nil
}

func (reader *StatsReader) userStateError(
	ctx context.Context,
	queries *databasepostgres.Queries,
	role domain.ManagedRole,
	userID int32,
	wrongState error,
) error {
	status, err := queries.GetManagedUserState(ctx, databasepostgres.GetManagedUserStateParams{ID: userID, Role: string(role)})
	if errors.Is(err, pgx.ErrNoRows) || (err == nil && status == "deleted") {
		return domain.ErrUserNotFound
	}
	if err != nil {
		return fmt.Errorf("check account state: %w", err)
	}
	return wrongState
}

func (reader *StatsReader) Suspend(
	ctx context.Context,
	role domain.ManagedRole,
	userID int,
	adminID int,
	reason string,
	at time.Time,
) error {
	if err := reader.validate(); err != nil {
		return err
	}
	id, err := pgutil.ToPositiveInt32(userID, "user id")
	if err != nil {
		return domain.ErrUserNotFound
	}
	suspendedBy, err := optionalAdminID(adminID)
	if err != nil {
		return err
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin suspension: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := reader.queries.WithTx(transaction)
	if _, err := queries.SuspendManagedUser(ctx, databasepostgres.SuspendManagedUserParams{ID: id, Role: string(role)}); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return reader.userStateError(ctx, queries, role, id, domain.ErrUserAlreadySuspended)
		}
		return fmt.Errorf("suspend account: %w", err)
	}
	if err := queries.RecordUserSuspension(ctx, databasepostgres.RecordUserSuspensionParams{
		UserID:      id,
		Reason:      reason,
		SuspendedAt: pgtype.Timestamptz{Time: at, Valid: true},
		SuspendedBy: suspendedBy,
	}); err != nil {
		return fmt.Errorf("record suspension: %w", err)
	}
	if err := queries.RevokeUserRefreshSessions(ctx, databasepostgres.RevokeUserRefreshSessionsParams{
		UserID:    id,
		RevokedAt: pgtype.Timestamptz{Time: at, Valid: true},
	}); err != nil {
		return fmt.Errorf("end sessions of suspended account: %w", err)
	}
	if role == domain.ManagedDriverRole {
		if err := queries.TakeSuspendedDriverOffline(ctx, id); err != nil {
			return fmt.Errorf("take suspended driver offline: %w", err)
		}
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit suspension: %w", err)
	}
	return nil
}

func (reader *StatsReader) Reactivate(ctx context.Context, role domain.ManagedRole, userID int) error {
	if err := reader.validate(); err != nil {
		return err
	}
	id, err := pgutil.ToPositiveInt32(userID, "user id")
	if err != nil {
		return domain.ErrUserNotFound
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin reactivation: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := reader.queries.WithTx(transaction)
	if _, err := queries.ReactivateManagedUser(ctx, databasepostgres.ReactivateManagedUserParams{ID: id, Role: string(role)}); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return reader.userStateError(ctx, queries, role, id, domain.ErrUserNotSuspended)
		}
		return fmt.Errorf("reactivate account: %w", err)
	}
	if err := queries.ClearUserSuspension(ctx, id); err != nil {
		return fmt.Errorf("clear suspension: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit reactivation: %w", err)
	}
	return nil
}
