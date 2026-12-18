package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	authports "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	creditpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/adapter/postgres"
	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type UserRepository struct {
	pool    *pgxpool.Pool
	queries *databasepostgres.Queries
}

var _ authports.VerifiedUserStore = (*UserRepository)(nil)
var _ authports.EmailChangeStore = (*UserRepository)(nil)
var _ authports.RegistrationAvailabilityChecker = (*UserRepository)(nil)

func NewUserRepository(pool *pgxpool.Pool) (*UserRepository, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	return &UserRepository{
		pool:    pool,
		queries: databasepostgres.New(pool),
	}, nil
}

func (repository *UserRepository) Create(ctx context.Context, account domain.User) (domain.User, error) {
	return repository.createAccount(ctx, account, nil, 0)
}

func (repository *UserRepository) CreateWithSession(
	ctx context.Context,
	account domain.User,
	session domain.RefreshSession,
) (domain.User, error) {
	return repository.createAccount(ctx, account, &session, 0)
}

func (repository *UserRepository) ReplaceUnverifiedDriverWithSession(
	ctx context.Context,
	staleUserID int,
	account domain.User,
	session domain.RefreshSession,
) (domain.User, error) {
	if staleUserID <= 0 || account.Role != domain.Driver {
		return domain.User{}, domain.ErrAccountConflict
	}
	return repository.createAccount(ctx, account, &session, staleUserID)
}

func (repository *UserRepository) createAccount(
	ctx context.Context,
	account domain.User,
	session *domain.RefreshSession,
	staleUserID int,
) (domain.User, error) {
	if err := repository.validate(); err != nil {
		return domain.User{}, fmt.Errorf("validate user repository: %w", err)
	}
	if err := validateUserRole(account.Role); err != nil {
		return domain.User{}, err
	}
	if session != nil && session.TokenHash == "" {
		return domain.User{}, fmt.Errorf("%w: refresh session token hash is required", domain.ErrRefreshSessionUnavailable)
	}

	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.User{}, fmt.Errorf("begin user creation transaction: %w", err)
	}
	defer func() {
		platformdatabase.Rollback(ctx, transaction)
	}()

	transactionQueries := repository.queries.WithTx(transaction)
	if staleUserID > 0 {
		if err := deleteUnverifiedDriver(ctx, transactionQueries, staleUserID); err != nil {
			return domain.User{}, err
		}
	}
	created, err := transactionQueries.CreateUser(ctx, databasepostgres.CreateUserParams{
		Name:         pgutil.ToText(account.Name),
		Phone:        account.Phone,
		Email:        account.Email,
		PasswordHash: account.PasswordHash,
		Role:         string(account.Role),
		IsVerified:   account.IsVerified,
	})
	if err != nil {
		if pgutil.IsUniqueViolation(err) {
			return domain.User{}, domain.ErrAccountConflict
		}
		return domain.User{}, fmt.Errorf("create user: %w", err)
	}

	switch account.Role {
	case domain.Driver:
		err = transactionQueries.CreateDriverProfile(ctx, databasepostgres.CreateDriverProfileParams{
			UserID:      created.ID,
			Name:        account.Name,
			VehicleType: account.VehicleType,
			PlateNumber: account.PlateNumber,
		})
	case domain.Passenger:
		err = transactionQueries.CreatePassengerProfile(ctx, databasepostgres.CreatePassengerProfileParams{
			UserID: created.ID,
			Name:   account.Name,
		})
	}
	if err != nil {
		return domain.User{}, fmt.Errorf("create %s profile: %w", account.Role, err)
	}
	if account.Role == domain.Driver {
		if _, err := creditpostgres.ApplyEntry(ctx, transactionQueries, creditdomain.WelcomeEntry(int(created.ID))); err != nil {
			return domain.User{}, fmt.Errorf("grant driver welcome credits: %w", err)
		}
	}

	if session != nil {
		if err := transactionQueries.CreateRefreshSession(ctx, databasepostgres.CreateRefreshSessionParams{
			UserID:    created.ID,
			TokenHash: session.TokenHash,
			ExpiresAt: pgutil.ToTimestamptz(session.ExpiresAt),
		}); err != nil {
			return domain.User{}, fmt.Errorf("%w: create initial refresh session: %w", domain.ErrRefreshSessionUnavailable, err)
		}
	}

	if err := transaction.Commit(ctx); err != nil {
		return domain.User{}, fmt.Errorf("commit user creation transaction: %w", err)
	}

	result := fromPostgresUser(created)
	result.Name = account.Name
	result.VehicleType = account.VehicleType
	result.PlateNumber = account.PlateNumber
	return result, nil
}

func deleteUnverifiedDriver(ctx context.Context, queries *databasepostgres.Queries, userID int) error {
	dbUserID, err := pgutil.ToInt32(userID, "stale driver id")
	if err != nil {
		return fmt.Errorf("convert stale driver id: %w", err)
	}
	rows, err := queries.DeleteUnverifiedDriver(ctx, dbUserID)
	if err != nil {
		if pgutil.IsForeignKeyViolation(err) {
			return domain.ErrAccountConflict
		}
		return fmt.Errorf("delete unverified driver %d: %w", userID, err)
	}
	if rows == 0 {
		return domain.ErrAccountConflict
	}
	return nil
}

func (repository *UserRepository) MarkVerified(ctx context.Context, userID int) error {
	if err := repository.validate(); err != nil {
		return fmt.Errorf("validate user repository: %w", err)
	}
	dbUserID, err := pgutil.ToInt32(userID, "user id")
	if err != nil {
		return fmt.Errorf("convert user id: %w", err)
	}

	rows, err := repository.queries.MarkUserVerified(ctx, dbUserID)
	if err != nil {
		return fmt.Errorf("mark user %d verified: %w", userID, err)
	}
	if rows == 0 {
		return fmt.Errorf("mark user %d verified: %w", userID, domain.ErrInvalidOTP)
	}
	return nil
}

func (repository *UserRepository) MarkVerifiedWithSession(
	ctx context.Context,
	userID int,
	session domain.RefreshSession,
) error {
	if err := repository.validate(); err != nil {
		return fmt.Errorf("validate user repository: %w", err)
	}
	if session.TokenHash == "" {
		return fmt.Errorf("%w: refresh session token hash is required", domain.ErrRefreshSessionUnavailable)
	}
	dbUserID, err := pgutil.ToInt32(userID, "user id")
	if err != nil {
		return fmt.Errorf("convert user id: %w", err)
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin verification transaction: %w", err)
	}
	defer func() {
		platformdatabase.Rollback(ctx, transaction)
	}()

	txQueries := repository.queries.WithTx(transaction)
	rows, err := txQueries.MarkUserVerified(ctx, dbUserID)
	if err != nil {
		return fmt.Errorf("mark user %d verified: %w", userID, err)
	}
	if rows == 0 {
		return fmt.Errorf("mark user %d verified: %w", userID, domain.ErrInvalidOTP)
	}
	if err := txQueries.CreateRefreshSession(ctx, databasepostgres.CreateRefreshSessionParams{
		UserID:    dbUserID,
		TokenHash: session.TokenHash,
		ExpiresAt: pgutil.ToTimestamptz(session.ExpiresAt),
	}); err != nil {
		return fmt.Errorf("%w: create verified refresh session: %w", domain.ErrRefreshSessionUnavailable, err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit verification transaction: %w", err)
	}
	return nil
}

func (repository *UserRepository) FindByEmail(ctx context.Context, email string) (domain.User, error) {
	if err := repository.validate(); err != nil {
		return domain.User{}, fmt.Errorf("validate user repository: %w", err)
	}
	account, err := repository.queries.GetUserByEmail(ctx, email)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.User{}, domain.ErrUserNotFound
	}
	if err != nil {
		return domain.User{}, fmt.Errorf("find user by email: %w", err)
	}
	profile, err := repository.withProfile(ctx, fromPostgresUser(account))
	if err != nil {
		return domain.User{}, fmt.Errorf("load user profile: %w", err)
	}
	return profile, nil
}

func (repository *UserRepository) FindByID(ctx context.Context, userID int) (domain.User, error) {
	if err := repository.validate(); err != nil {
		return domain.User{}, fmt.Errorf("validate user repository: %w", err)
	}
	dbUserID, err := pgutil.ToInt32(userID, "user id")
	if err != nil {
		return domain.User{}, fmt.Errorf("convert user id: %w", err)
	}

	account, err := repository.queries.GetUserByID(ctx, dbUserID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.User{}, domain.ErrUserNotFound
	}
	if err != nil {
		return domain.User{}, fmt.Errorf("find user by id: %w", err)
	}
	profile, err := repository.withProfile(ctx, fromPostgresUser(account))
	if err != nil {
		return domain.User{}, fmt.Errorf("load user profile: %w", err)
	}
	return profile, nil
}

func (repository *UserRepository) PhoneTakenByAnotherUser(
	ctx context.Context,
	phone string,
	excludeUserID int,
) (bool, error) {
	if err := repository.validate(); err != nil {
		return false, fmt.Errorf("validate user repository: %w", err)
	}
	dbExcludeUserID, err := pgutil.ToNonNegativeInt32(excludeUserID, "exclude user id")
	if err != nil {
		return false, fmt.Errorf("convert exclude user id: %w", err)
	}
	taken, err := repository.queries.PhoneTakenByAnotherUser(ctx, databasepostgres.PhoneTakenByAnotherUserParams{
		Phone:         phone,
		ExcludeUserID: dbExcludeUserID,
	})
	if err != nil {
		return false, fmt.Errorf("check existing phone number: %w", err)
	}
	return taken, nil
}

func (repository *UserRepository) DriverHasUploadedDocuments(
	ctx context.Context,
	driverID int,
) (bool, error) {
	if err := repository.validate(); err != nil {
		return false, fmt.Errorf("validate user repository: %w", err)
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return false, fmt.Errorf("convert driver id: %w", err)
	}
	hasDocuments, err := repository.queries.DriverHasUploadedDocuments(ctx, dbDriverID)
	if err != nil {
		return false, fmt.Errorf("check driver uploaded documents: %w", err)
	}
	return hasDocuments, nil
}

func (repository *UserRepository) UpdatePasswordAndRevokeSessions(
	ctx context.Context,
	expected domain.User,
	passwordHash string,
) error {
	return repository.changeCredential(ctx, expected, domain.ErrPasswordResetStale, func(queries *databasepostgres.Queries, userID int32) error {
		rows, err := queries.UpdateUserPassword(ctx, databasepostgres.UpdateUserPasswordParams{
			ID:           userID,
			PasswordHash: passwordHash,
		})
		if err != nil {
			return fmt.Errorf("update password: %w", err)
		}
		if rows != 1 {
			return domain.ErrPasswordResetStale
		}
		return nil
	})
}

func (repository *UserRepository) changeCredential(
	ctx context.Context,
	expected domain.User,
	stale error,
	update func(*databasepostgres.Queries, int32) error,
) error {
	if err := repository.validate(); err != nil {
		return fmt.Errorf("validate user repository: %w", err)
	}
	dbUserID, err := pgutil.ToInt32(expected.ID, "user id")
	if err != nil {
		return fmt.Errorf("convert user id: %w", err)
	}

	err = pgx.BeginFunc(ctx, repository.pool, func(tx pgx.Tx) error {
		queries := repository.queries.WithTx(tx)
		current, err := queries.LockUserByID(ctx, dbUserID)
		if errors.Is(err, pgx.ErrNoRows) {
			return stale
		}
		if err != nil {
			return fmt.Errorf("lock account for credential change: %w", err)
		}
		if current.Email != expected.Email || current.PasswordHash != expected.PasswordHash ||
			current.Role != string(expected.Role) || current.AccountStatus != "active" {
			return stale
		}
		if err := update(queries, dbUserID); err != nil {
			return err
		}
		if err := queries.RevokeUserRefreshSessions(ctx, databasepostgres.RevokeUserRefreshSessionsParams{
			UserID:    dbUserID,
			RevokedAt: pgutil.ToTimestamptz(time.Now().UTC()),
		}); err != nil {
			return fmt.Errorf("%w: revoke refresh sessions: %w", domain.ErrRefreshSessionUnavailable, err)
		}
		return nil
	})
	if err != nil {
		return fmt.Errorf("change credentials for account %d: %w", expected.ID, err)
	}
	return nil
}

func (repository *UserRepository) UpgradePasswordHash(
	ctx context.Context,
	userID int,
	expectedHash string,
	passwordHash string,
) (bool, error) {
	if err := repository.validate(); err != nil {
		return false, fmt.Errorf("validate user repository: %w", err)
	}
	dbUserID, err := pgutil.ToInt32(userID, "user id")
	if err != nil {
		return false, fmt.Errorf("convert user id: %w", err)
	}
	rows, err := repository.queries.UpgradeUserPasswordHash(ctx, databasepostgres.UpgradeUserPasswordHashParams{
		ID:           dbUserID,
		PasswordHash: passwordHash,
		ExpectedHash: expectedHash,
	})
	if err != nil {
		return false, fmt.Errorf("upgrade password hash for user %d: %w", userID, err)
	}
	return rows > 0, nil
}

func (repository *UserRepository) UpdateEmailAndRevokeSessions(
	ctx context.Context,
	expected domain.User,
	newEmail string,
) error {
	return repository.changeCredential(ctx, expected, domain.ErrEmailChangeStale, func(queries *databasepostgres.Queries, userID int32) error {
		rows, err := queries.UpdateUserEmail(ctx, databasepostgres.UpdateUserEmailParams{
			UserID:        userID,
			ExpectedEmail: expected.Email,
			NewEmail:      newEmail,
		})
		if pgutil.IsUniqueViolation(err) {
			return domain.ErrEmailTaken
		}
		if err != nil {
			return fmt.Errorf("update email: %w", err)
		}
		if rows != 1 {
			return domain.ErrEmailChangeStale
		}
		return nil
	})
}

func (repository *UserRepository) withProfile(ctx context.Context, account domain.User) (domain.User, error) {
	switch account.Role {
	case domain.Driver:
		userID, err := pgutil.ToPositiveInt32(account.ID, "user id")
		if err != nil {
			return domain.User{}, err
		}
		profile, err := repository.queries.GetDriverProfileByUserID(ctx, userID)
		if err != nil {
			return domain.User{}, fmt.Errorf("find driver profile for user %d: %w", account.ID, err)
		}
		account.Name = profile.Name
		account.VehicleType = profile.VehicleType
		account.PlateNumber = profile.PlateNumber
	case domain.Passenger:
		userID, err := pgutil.ToPositiveInt32(account.ID, "user id")
		if err != nil {
			return domain.User{}, err
		}
		profile, err := repository.queries.GetPassengerProfileByUserID(ctx, userID)
		if err != nil {
			return domain.User{}, fmt.Errorf("find passenger profile for user %d: %w", account.ID, err)
		}
		account.Name = profile.Name
	case domain.Admin:
	default:
		return domain.User{}, domain.ErrInvalidRole
	}
	return account, nil
}

func (repository *UserRepository) validate() error {
	if repository == nil {
		return errors.New("postgresql user repository is not initialized")
	}
	if repository.pool == nil || repository.queries == nil {
		return errors.New("postgresql user repository is not initialized")
	}
	return nil
}

func validateUserRole(role domain.Role) error {
	switch role {
	case domain.Driver, domain.Passenger:
		return nil
	default:
		return domain.ErrInvalidRole
	}
}

func fromPostgresUser(account databasepostgres.User) domain.User {
	return domain.User{
		ID:            int(account.ID),
		Email:         account.Email,
		Phone:         account.Phone,
		Name:          pgutil.TextValue(account.Name),
		Role:          domain.Role(account.Role),
		PasswordHash:  account.PasswordHash,
		IsVerified:    account.IsVerified,
		AccountStatus: account.AccountStatus,
	}
}

func (repository *UserRepository) DeleteAccount(ctx context.Context, expected domain.User) ([]string, error) {
	if err := repository.validate(); err != nil {
		return nil, fmt.Errorf("validate user repository: %w", err)
	}
	userID, err := pgutil.ToInt32(expected.ID, "user id")
	if err != nil {
		return nil, fmt.Errorf("convert user id: %w", err)
	}
	var removedFiles []string
	err = pgx.BeginFunc(ctx, repository.pool, func(tx pgx.Tx) error {
		queries := repository.queries.WithTx(tx)
		current, err := queries.LockUserByID(ctx, userID)
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.ErrPasswordResetStale
		}
		if err != nil {
			return fmt.Errorf("lock account for deletion: %w", err)
		}
		if current.Email != expected.Email || current.PasswordHash != expected.PasswordHash ||
			current.Role != string(expected.Role) || current.AccountStatus != "active" {
			return domain.ErrPasswordResetStale
		}
		busy, err := queries.UserHasOpenCommitments(ctx, userID)
		if err != nil {
			return fmt.Errorf("check open rides and requests: %w", err)
		}
		if busy {
			return domain.ErrAccountBusy
		}
		switch expected.Role {
		case domain.Driver:
			balance, err := queries.DriverWalletBalance(ctx, userID)
			if err != nil {
				return fmt.Errorf("read driver wallet balance: %w", err)
			}
			if balance != 0 {
				return domain.ErrWalletNotSettled
			}
			if err := queries.AnonymizeDriverProfile(ctx, userID); err != nil {
				return fmt.Errorf("clear driver profile: %w", err)
			}
		case domain.Passenger:
			avatarKey, err := queries.PassengerAvatarStorageKey(ctx, userID)
			if err != nil {
				return fmt.Errorf("read profile picture: %w", err)
			}
			if avatarKey != "" {
				removedFiles = append(removedFiles, avatarKey)
			}
			if err := queries.AnonymizePassengerProfile(ctx, userID); err != nil {
				return fmt.Errorf("clear passenger profile: %w", err)
			}
			if err := queries.ClearReviewerName(ctx, userID); err != nil {
				return fmt.Errorf("clear reviewer name: %w", err)
			}
		}
		if err := queries.DeleteUserNotifications(ctx, userID); err != nil {
			return fmt.Errorf("delete notifications: %w", err)
		}
		rows, err := queries.AnonymizeUser(ctx, userID)
		if err != nil {
			return fmt.Errorf("clear account details: %w", err)
		}
		if rows != 1 {
			return domain.ErrPasswordResetStale
		}
		if err := queries.RevokeUserRefreshSessions(ctx, databasepostgres.RevokeUserRefreshSessionsParams{
			UserID:    userID,
			RevokedAt: pgutil.ToTimestamptz(time.Now().UTC()),
		}); err != nil {
			return fmt.Errorf("revoke refresh sessions: %w", err)
		}
		return nil
	})
	if err != nil {
		return nil, fmt.Errorf("delete account %d: %w", expected.ID, err)
	}
	return removedFiles, nil
}
