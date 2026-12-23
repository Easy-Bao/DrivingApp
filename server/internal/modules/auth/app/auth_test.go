package app_test

import (
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"testing"
	"time"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

type repository struct {
	users                map[string]domain.User
	sessions             []domain.RefreshSession
	next                 int
	createWithSessionErr error
}

func (r *repository) Create(_ context.Context, account domain.User) (domain.User, error) {
	r.next++
	account.ID = r.next
	r.users[account.Email] = account
	return account, nil
}
func (r *repository) CreateWithSession(
	ctx context.Context,
	account domain.User,
	session domain.RefreshSession,
) (domain.User, error) {
	if r.createWithSessionErr != nil {
		return domain.User{}, r.createWithSessionErr
	}
	created, err := r.Create(ctx, account)
	if err != nil {
		return domain.User{}, err
	}
	session.UserID = created.ID
	r.sessions = append(r.sessions, session)
	return created, nil
}

func (r *repository) ReplaceUnverifiedDriverWithSession(
	ctx context.Context,
	_ int,
	account domain.User,
	session domain.RefreshSession,
) (domain.User, error) {
	return r.CreateWithSession(ctx, account, session)
}
func (r *repository) FindByEmail(_ context.Context, email string) (domain.User, error) {
	account, ok := r.users[email]
	if !ok {
		return domain.User{}, domain.ErrUserNotFound
	}
	return account, nil
}
func (r *repository) FindByID(_ context.Context, id int) (domain.User, error) {
	for _, account := range r.users {
		if account.ID == id {
			return account, nil
		}
	}
	return domain.User{}, domain.ErrUserNotFound
}
func (r *repository) UpdatePasswordAndRevokeSessions(_ context.Context, expected domain.User, passwordHash string) error {
	for email, account := range r.users {
		if account.ID == expected.ID {
			account.PasswordHash = passwordHash
			r.users[email] = account
		}
	}
	return nil
}

type issuer struct{}

func (issuer) Issue(subject string) (string, error) { return "token:" + subject, nil }
func (issuer) IssueWithRole(subject, _ string) (string, error) {
	return "token:" + subject, nil
}

func TestAuthenticateRejectsAccountWithoutStoredCredential(t *testing.T) {
	const email = "passenger@example.test"
	const testPassword = "synthetic-password"
	repo := &repository{users: map[string]domain.User{
		email: {ID: 1, Email: email, Role: domain.Passenger},
	}}
	service := authapp.NewAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repo,
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
		DummyHash:  testPasswordHash(t, testPassword),
	})

	_, tokens, err := service.ExecuteSession(t.Context(), email, testPassword)
	if !errors.Is(err, domain.ErrInvalidCredentials) || tokens != (authapp.SessionTokens{}) {
		t.Fatalf("authentication without a stored credential: error = %v, issued credentials = %t",
			err, tokens != (authapp.SessionTokens{}))
	}
}

func TestPassengerAndDriverRegistrationUseCases(t *testing.T) {
	repository := &repository{users: map[string]domain.User{}}
	service := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})
	passenger, passengerToken, err := service.Passenger(
		context.Background(),
		authapp.RegisterInput{
			Email:    "passenger@example.test",
			Phone:    "+639171234501",
			Name:     "Passenger",
			Password: "secret-8",
		},
	)
	if err != nil || passenger.Role != domain.Passenger || passengerToken != "token:1" {
		t.Fatalf("passenger registration = %#v, %q, %v", passenger, passengerToken, err)
	}
	driver, driverToken, err := service.Driver(
		context.Background(),
		authapp.RegisterInput{
			Email:       "driver@example.test",
			Phone:       "+639171234502",
			Name:        "Juan D. Driver",
			Password:    "secret-8",
			VehicleType: "Tricycle",
			PlateNumber: "ABC 123",
		},
	)
	if err != nil || driver.Role != domain.Driver || driverToken != "token:2" {
		t.Fatalf("driver registration = %#v, %q, %v", driver, driverToken, err)
	}
}

func TestAuthenticationRejectsWrongPassword(t *testing.T) {
	repository := &repository{users: map[string]domain.User{}}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   sessions,
	})
	_, _, _ = register.Passenger(
		context.Background(),
		authapp.RegisterInput{
			Email:    "user@example.test",
			Phone:    "+639171234503",
			Name:     "User",
			Password: "secret-8",
		},
	)
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   sessions,
	})
	_, _, err := authenticate.Execute(
		context.Background(),
		"user@example.test",
		"wrong",
	)
	if !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("expected invalid credentials, got %v", err)
	}
}

func TestRegistrationRejectsIncompleteRoleContracts(t *testing.T) {
	service := newTestRegisterService(authapp.RegisterDependencies{
		Repository: &repository{users: map[string]domain.User{}},
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})

	if _, _, err := service.Passenger(context.Background(), authapp.RegisterInput{
		Email: "passenger@example.test", Name: "Passenger", Password: "secret-8",
	}); !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("missing passenger phone error = %v", err)
	}
	if _, _, err := service.Driver(context.Background(), authapp.RegisterInput{
		Email: "driver@example.test", Phone: "+639171234504", Name: "Driver", Password: "secret-8",
	}); !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("missing vehicle contract error = %v", err)
	}
}

func TestAuthenticationNormalizesEmailBeforeLookup(t *testing.T) {
	repository := &repository{users: map[string]domain.User{
		"passenger@example.test": {
			ID:           9,
			Email:        "passenger@example.test",
			Role:         domain.Passenger,
			PasswordHash: testPasswordHash(t, "secret-8"),
		},
	}}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})

	if _, _, err := authenticate.Execute(context.Background(), " PASSENGER@EXAMPLE.TEST ", "secret-8"); err != nil {
		t.Fatalf("normalized login returned error: %v", err)
	}
}

func TestAuthenticationUpgradesLegacyPasswordHashAfterSuccessfulLogin(t *testing.T) {
	digest := sha256.Sum256([]byte("legacy-8"))
	legacyHash := hex.EncodeToString(digest[:])
	repository := &repository{users: map[string]domain.User{
		"legacy@example.test": {
			ID:           7,
			Email:        "legacy@example.test",
			Role:         domain.Passenger,
			PasswordHash: legacyHash,
		},
	}}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})
	if _, _, err := authenticate.Execute(context.Background(), "legacy@example.test", "legacy-8"); err != nil {
		t.Fatalf("legacy authentication returned error: %v", err)
	}
	if repository.users["legacy@example.test"].PasswordHash == legacyHash {
		t.Fatal("expected successful login to replace the legacy hash")
	}
}

type resetDuringLoginRepository struct {
	*repository
	resetHash string
}

func (r *resetDuringLoginRepository) UpgradePasswordHash(ctx context.Context, id int, expectedHash, passwordHash string) (bool, error) {
	account, err := r.repository.FindByID(ctx, id)
	if err != nil {
		return false, err
	}
	if err := r.repository.UpdatePasswordAndRevokeSessions(ctx, account, r.resetHash); err != nil {
		return false, err
	}
	return r.repository.UpgradePasswordHash(ctx, id, expectedHash, passwordHash)
}

func TestConcurrentPasswordResetBeatsLegacyUpgradeAndOldPasswordSession(t *testing.T) {
	digest := sha256.Sum256([]byte("legacy-8"))
	legacyHash := hex.EncodeToString(digest[:])
	base := &repository{users: map[string]domain.User{
		"legacy@example.test": {
			ID:           7,
			Email:        "legacy@example.test",
			Role:         domain.Passenger,
			PasswordHash: legacyHash,
		},
	}}
	const resetHash = "hash-from-password-reset"
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: &resetDuringLoginRepository{repository: base, resetHash: resetHash},
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})

	_, _, err := authenticate.Execute(context.Background(), "legacy@example.test", "legacy-8")
	if !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("Execute() error = %v, want invalid credentials", err)
	}
	if got := base.users["legacy@example.test"].PasswordHash; got != resetHash {
		t.Fatalf("password hash = %q, want the reset hash %q", got, resetHash)
	}
}

func TestAuthenticationRejectsSuspendedAccount(t *testing.T) {
	repository := &repository{users: map[string]domain.User{
		"suspended@example.test": {
			ID:            10,
			Email:         "suspended@example.test",
			Role:          domain.Passenger,
			PasswordHash:  testPasswordHash(t, "secret-8"),
			AccountStatus: "suspended",
		},
	}}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})
	if _, _, err := authenticate.Execute(context.Background(), "suspended@example.test", "secret-8"); !errors.Is(err, domain.ErrAccountSuspended) {
		t.Fatalf("expected ErrAccountSuspended, got %v", err)
	}
}

func TestAuthenticationNonExistentUserAndBlankPasswordHash(t *testing.T) {
	repository := &repository{users: map[string]domain.User{
		"oauth@example.test": {
			ID:           11,
			Email:        "oauth@example.test",
			Role:         domain.Passenger,
			PasswordHash: "",
		},
	}}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   newTestRefreshSessionStore(),
	})

	if _, _, err := authenticate.Execute(context.Background(), "ghost@example.test", "wrong-password"); !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("nonexistent user error = %v, want ErrInvalidCredentials", err)
	}

	if _, _, err := authenticate.Execute(context.Background(), "oauth@example.test", "wrong-password"); !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("blank hash user error = %v, want ErrInvalidCredentials", err)
	}
}

type failingFindByIDRepository struct {
	*repository
	findByIDErr error
}

func (r *failingFindByIDRepository) FindByID(context.Context, int) (domain.User, error) {
	return domain.User{}, r.findByIDErr
}

func TestCredentialRecheckRevokesOnlyNewlyIssuedSession(t *testing.T) {
	base := &repository{users: map[string]domain.User{
		"user@example.test": {
			ID:           21,
			Email:        "user@example.test",
			Role:         domain.Passenger,
			PasswordHash: testPasswordHash(t, "secret-8"),
		},
	}}
	sessions := newTestRefreshSessionStore()
	existingService := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: base,
		Tokens:     issuer{},
		Sessions:   sessions,
	})
	_, deviceA, err := existingService.ExecuteSession(context.Background(), "user@example.test", "secret-8")
	if err != nil {
		t.Fatalf("device A login: %v", err)
	}

	failingService := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: &failingFindByIDRepository{
			repository:  base,
			findByIDErr: context.Canceled,
		},
		Tokens:   issuer{},
		Sessions: sessions,
	})
	if _, _, err := failingService.ExecuteSession(context.Background(), "user@example.test", "secret-8"); !errors.Is(err, context.Canceled) {
		t.Fatalf("device B login error = %v, want context.Canceled", err)
	}

	if _, err := existingService.Refresh(context.Background(), deviceA.RefreshToken); err != nil {
		t.Fatalf("device A session was unexpectedly revoked: %v", err)
	}
}

func (r *repository) UpgradePasswordHash(_ context.Context, id int, expectedHash, passwordHash string) (bool, error) {
	for email, account := range r.users {
		if account.ID == id && account.PasswordHash == expectedHash {
			account.PasswordHash = passwordHash
			r.users[email] = account
			return true, nil
		}
	}
	return false, nil
}

func TestSessionLoginWithholdsTokensFromUnverifiedPassengers(t *testing.T) {
	sessions := newTestRefreshSessionStore()
	repository := &repository{users: map[string]domain.User{
		"pending@example.test": {
			ID:           11,
			Email:        "pending@example.test",
			Role:         domain.Passenger,
			PasswordHash: testPasswordHash(t, "secret-8"),
		},
		"new-driver@example.test": {
			ID:           12,
			Email:        "new-driver@example.test",
			Role:         domain.Driver,
			PasswordHash: testPasswordHash(t, "secret-8"),
		},
	}}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   sessions,
	})

	account, tokens, err := authenticate.ExecuteSessionAs(
		context.Background(),
		"pending@example.test",
		"secret-8",
		domain.Passenger,
	)
	if !errors.Is(err, domain.ErrVerificationRequired) {
		t.Fatalf("unverified passenger error = %v, want verification required", err)
	}
	if tokens.AccessToken != "" || tokens.RefreshToken != "" || len(sessions.sessions) != 0 {
		t.Fatal("an unverified passenger login must not issue a session")
	}
	if account.Email != "pending@example.test" {
		t.Fatalf("account email = %q", account.Email)
	}

	if _, tokens, err := authenticate.ExecuteSessionAs(
		context.Background(),
		"new-driver@example.test",
		"secret-8",
		domain.Driver,
	); err != nil || tokens.RefreshToken == "" {
		t.Fatalf("unverified driver login: tokens=%+v err=%v", tokens, err)
	}
}

type reuseSpySessionStore struct {
	*testRefreshSessionStore
	revoked []string
}

func (store *reuseSpySessionStore) Revoke(ctx context.Context, tokenHash string, now time.Time) error {
	store.revoked = append(store.revoked, tokenHash)
	return store.testRefreshSessionStore.Revoke(ctx, tokenHash, now)
}

func TestRefreshEndsTheSessionFamilyWhenARetiredTokenIsReplayed(t *testing.T) {
	sessions := &reuseSpySessionStore{testRefreshSessionStore: newTestRefreshSessionStore()}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: &repository{users: map[string]domain.User{}},
		Tokens:     issuer{},
		Sessions:   sessions,
	})
	retired := base64.RawURLEncoding.EncodeToString(make([]byte, 32))

	if _, err := authenticate.Refresh(context.Background(), retired); !errors.Is(err, domain.ErrInvalidRefreshToken) {
		t.Fatalf("Refresh() error = %v, want invalid refresh token", err)
	}
	if len(sessions.revoked) != 1 || sessions.revoked[0] != authapp.HashRefreshToken(retired) {
		t.Fatalf("revoked families = %v, want the replayed token family", sessions.revoked)
	}
}

func TestAdminAccountsSignInOnlyThroughTheAdminLogin(t *testing.T) {
	sessions := newTestRefreshSessionStore()
	repository := &repository{users: map[string]domain.User{
		"admin@example.test": {
			ID:           21,
			Email:        "admin@example.test",
			Role:         domain.Admin,
			IsVerified:   true,
			PasswordHash: testPasswordHash(t, "secret-8"),
		},
		"rider@example.test": {
			ID:           22,
			Email:        "rider@example.test",
			Role:         domain.Passenger,
			IsVerified:   true,
			PasswordHash: testPasswordHash(t, "secret-8"),
		},
	}}
	authenticate := newTestAuthenticateService(authapp.AuthenticateDependencies{
		Repository: repository,
		Tokens:     issuer{},
		Sessions:   sessions,
	})
	ctx := context.Background()

	for _, role := range []domain.Role{"", domain.Passenger, domain.Driver} {
		if _, _, err := authenticate.ExecuteSessionAs(ctx, "admin@example.test", "secret-8", role); !errors.Is(err, domain.ErrInvalidCredentials) {
			t.Fatalf("admin login through role %q: err = %v, want invalid credentials", role, err)
		}
	}
	if _, _, err := authenticate.ExecuteSessionAs(ctx, "rider@example.test", "secret-8", domain.Admin); !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("passenger through admin login: err = %v, want invalid credentials", err)
	}
	account, tokens, err := authenticate.ExecuteSessionAs(ctx, "admin@example.test", "secret-8", domain.Admin)
	if err != nil || tokens.AccessToken == "" || account.Role != domain.Admin {
		t.Fatalf("admin login: account=%+v tokens=%+v err=%v", account, tokens, err)
	}
}
