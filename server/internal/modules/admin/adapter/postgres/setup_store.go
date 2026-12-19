package postgres

import (
	"context"
	"errors"
	"fmt"
	"strconv"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
)

const adminCreatedAction = "operator.created"

var _ adminapp.AdminSetupStore = (*StatsReader)(nil)

func takenContact(ctx context.Context, queries *databasepostgres.Queries, setup domain.AdminSetup) error {
	taken, err := queries.AccountContactsTaken(ctx, databasepostgres.AccountContactsTakenParams{
		Email: setup.Email,
		Phone: setup.Phone,
	})
	switch {
	case err != nil:
		return domain.ErrAdminSetupTaken
	case taken.EmailTaken:
		return domain.ErrAdminSetupEmailTaken
	case taken.PhoneTaken:
		return domain.ErrAdminSetupPhoneTaken
	default:
		return domain.ErrAdminSetupTaken
	}
}

func (reader *StatsReader) AdminAccountExists(ctx context.Context) (bool, error) {
	if err := reader.validate(); err != nil {
		return false, err
	}
	exists, err := reader.queries.AdminAccountExists(ctx)
	if err != nil {
		return false, fmt.Errorf("check for an admin account: %w", err)
	}
	return exists, nil
}

func (reader *StatsReader) CreateFirstAdmin(
	ctx context.Context,
	setup domain.AdminSetup,
	passwordHash, requestID string,
) (int, error) {
	if err := reader.validate(); err != nil {
		return 0, err
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return 0, fmt.Errorf("begin admin setup transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)

	queries := reader.queries.WithTx(transaction)
	if err := queries.LockAdminSetup(ctx); err != nil {
		return 0, fmt.Errorf("lock admin setup: %w", err)
	}
	exists, err := queries.AdminAccountExists(ctx)
	if err != nil {
		return 0, fmt.Errorf("check for an admin account: %w", err)
	}
	if exists {
		return 0, domain.ErrAdminSetupClosed
	}
	id, err := queries.CreateAdminAccount(ctx, databasepostgres.CreateAdminAccountParams{
		Name:         pgutil.ToText(setup.Name),
		Phone:        setup.Phone,
		Email:        setup.Email,
		PasswordHash: passwordHash,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return 0, takenContact(ctx, queries, setup)
	}
	if err != nil {
		return 0, fmt.Errorf("insert admin account: %w", err)
	}
	if err := queries.RecordAdminAuditEvent(ctx, databasepostgres.RecordAdminAuditEventParams{
		ActorID:    id,
		Action:     adminCreatedAction,
		TargetType: "user",
		TargetID:   pgutil.ToText(strconv.Itoa(int(id))),
		Outcome:    "success",
		RequestID:  requestID,
	}); err != nil {
		return 0, fmt.Errorf("record admin setup: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return 0, fmt.Errorf("commit admin setup: %w", err)
	}
	return int(id), nil
}
