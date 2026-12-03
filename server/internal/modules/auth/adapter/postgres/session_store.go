package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	authports "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
)

// RefreshSessionRepository stores only refresh-token digests and keeps
// rotation atomic through a PostgreSQL row lock.
type RefreshSessionRepository struct {
	pool    *pgxpool.Pool
	queries *databasepostgres.Queries
}

var _ authports.SessionStore = (*RefreshSessionRepository)(nil)

func NewRefreshSessionRepository(pool *pgxpool.Pool) (*RefreshSessionRepository, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	return &RefreshSessionRepository{
		pool:    pool,
		queries: databasepostgres.New(pool),
	}, nil
}

func (repository *RefreshSessionRepository) Create(ctx context.Context, session domain.RefreshSession) error {
	if err := repository.validate(); err != nil {
		return fmt.Errorf("validate refresh session repository: %w", err)
	}
	userID, err := pgutil.ToInt32(session.UserID, "user id")
	if err != nil {
		return fmt.Errorf("convert refresh session user id: %w", err)
	}
	if err := repository.queries.CreateRefreshSession(ctx, databasepostgres.CreateRefreshSessionParams{
		UserID:    userID,
		TokenHash: session.TokenHash,
		ExpiresAt: pgutil.ToTimestamptz(session.ExpiresAt),
	}); err != nil {
		return fmt.Errorf("create refresh session: %w", err)
	}
	return nil
}

func (repository *RefreshSessionRepository) FindActive(
	ctx context.Context,
	tokenHash string,
	now time.Time,
) (domain.RefreshSession, error) {
	if err := repository.validate(); err != nil {
		return domain.RefreshSession{}, fmt.Errorf("validate refresh session repository: %w", err)
	}
	row, err := repository.queries.GetActiveRefreshSession(ctx, databasepostgres.GetActiveRefreshSessionParams{
		TokenHash: tokenHash,
		Now:       pgutil.ToTimestamptz(now),
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.RefreshSession{}, domain.ErrInvalidRefreshToken
	}
	if err != nil {
		return domain.RefreshSession{}, fmt.Errorf("find active refresh session: %w", err)
	}
	session, err := fromPostgresRefreshSession(row.UserID, row.TokenHash, row.ExpiresAt)
	if err != nil {
		return domain.RefreshSession{}, fmt.Errorf("map active refresh session: %w", err)
	}
	return session, nil
}

func (repository *RefreshSessionRepository) Rotate(
	ctx context.Context,
	tokenHash string,
	replacement domain.RefreshSession,
	now time.Time,
) error {
	if err := repository.validate(); err != nil {
		return fmt.Errorf("validate refresh session repository: %w", err)
	}
	replacementUserID, err := pgutil.ToInt32(replacement.UserID, "user id")
	if err != nil {
		return fmt.Errorf("convert replacement refresh session user id: %w", err)
	}

	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin refresh session rotation: %w", err)
	}
	defer func() {
		platformdatabase.Rollback(ctx, transaction)
	}()

	transactionQueries := repository.queries.WithTx(transaction)
	account, err := transactionQueries.LockUserByID(ctx, replacementUserID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.ErrInvalidRefreshToken
	}
	if err != nil {
		return fmt.Errorf("lock account for refresh rotation: %w", err)
	}
	// The caller checked the account before this lock; a suspension committed
	// in between must still stop the new session.
	if account.AccountStatus != "active" {
		return domain.ErrAccountSuspended
	}
	current, err := transactionQueries.GetActiveRefreshSessionForUpdate(
		ctx,
		databasepostgres.GetActiveRefreshSessionForUpdateParams{
			TokenHash: tokenHash,
			Now:       pgutil.ToTimestamptz(now),
		},
	)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.ErrInvalidRefreshToken
	}
	if err != nil {
		return fmt.Errorf("load refresh session for rotation: %w", err)
	}
	if current.UserID != replacementUserID {
		return domain.ErrInvalidRefreshToken
	}

	if err := transactionQueries.RevokeOtherRefreshSessionsInFamily(
		ctx,
		databasepostgres.RevokeOtherRefreshSessionsInFamilyParams{
			FamilyID: current.FamilyID,
			KeepID:   current.ID,
			Now:      pgutil.ToTimestamptz(now),
		},
	); err != nil {
		return fmt.Errorf("revoke sibling refresh sessions during rotation: %w", err)
	}
	rows, err := transactionQueries.RevokeRefreshSessionByID(ctx, databasepostgres.RevokeRefreshSessionByIDParams{
		ID:        current.ID,
		RevokedAt: pgutil.ToTimestamptz(now),
	})
	if err != nil {
		return fmt.Errorf("revoke refresh session during rotation: %w", err)
	}
	if rows != 1 {
		return domain.ErrInvalidRefreshToken
	}

	if err := transactionQueries.CreateRotatedRefreshSession(ctx, databasepostgres.CreateRotatedRefreshSessionParams{
		UserID:    replacementUserID,
		TokenHash: replacement.TokenHash,
		ExpiresAt: pgutil.ToTimestamptz(replacement.ExpiresAt),
		FamilyID:  current.FamilyID,
	}); err != nil {
		return fmt.Errorf("create replacement refresh session: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit refresh session rotation: %w", err)
	}
	return nil
}

// Revoke ends the session family the token belongs to: every session rotated
// from the same sign-in, including one minted from a copied token.
func (repository *RefreshSessionRepository) Revoke(ctx context.Context, tokenHash string, now time.Time) error {
	if err := repository.validate(); err != nil {
		return fmt.Errorf("validate refresh session repository: %w", err)
	}
	if _, err := repository.queries.RevokeRefreshSessionFamilyByTokenHash(
		ctx,
		databasepostgres.RevokeRefreshSessionFamilyByTokenHashParams{
			TokenHash: tokenHash,
			Now:       pgutil.ToTimestamptz(now),
		},
	); err != nil {
		return fmt.Errorf("revoke refresh session family: %w", err)
	}
	return nil
}

const _defaultPruneBatchSize = 500

// PruneExpired deletes expired and previously revoked refresh sessions in bounded batches.
func (repository *RefreshSessionRepository) PruneExpired(
	ctx context.Context,
	now time.Time,
	revokedBefore time.Time,
	batchSize int,
) (int64, error) {
	if err := repository.validate(); err != nil {
		return 0, fmt.Errorf("validate refresh session repository: %w", err)
	}
	if batchSize <= 0 {
		batchSize = _defaultPruneBatchSize
	}
	var total int64
	for range 10 {
		deleted, err := repository.queries.DeleteExpiredRefreshSessions(ctx, databasepostgres.DeleteExpiredRefreshSessionsParams{
			Now:           pgutil.ToTimestamptz(now.UTC()),
			RevokedBefore: pgutil.ToTimestamptz(revokedBefore.UTC()),
			Limit:         int32(batchSize),
		})
		if err != nil {
			return total, fmt.Errorf("prune expired refresh sessions: %w", err)
		}
		total += deleted
		if deleted < int64(batchSize) {
			break
		}
	}
	return total, nil
}

func (repository *RefreshSessionRepository) validate() error {
	if repository == nil {
		return errors.New("postgresql refresh session repository is not initialized")
	}
	if repository.pool == nil || repository.queries == nil {
		return errors.New("postgresql refresh session repository is not initialized")
	}
	return nil
}

func fromPostgresRefreshSession(
	userID int32,
	tokenHash string,
	expiresAt pgtype.Timestamptz,
) (domain.RefreshSession, error) {
	if !expiresAt.Valid {
		return domain.RefreshSession{}, errors.New("refresh session expiry is null")
	}
	return domain.RefreshSession{
		UserID:    int(userID),
		TokenHash: tokenHash,
		ExpiresAt: expiresAt.Time,
	}, nil
}
