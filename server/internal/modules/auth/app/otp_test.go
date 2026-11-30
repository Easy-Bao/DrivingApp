package app_test

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

type otpRepository struct {
	account domain.User
	marked  bool
}

func (repository *otpRepository) Create(context.Context, domain.User) (domain.User, error) {
	return repository.account, nil
}
func (repository *otpRepository) CreateWithSession(_ context.Context, _ domain.User, _ domain.RefreshSession) (domain.User, error) {
	return repository.account, nil
}
func (repository *otpRepository) FindByEmail(context.Context, string) (domain.User, error) {
	return repository.account, nil
}
func (repository *otpRepository) FindByID(context.Context, int) (domain.User, error) {
	return repository.account, nil
}
func (repository *otpRepository) UpdatePasswordAndRevokeSessions(context.Context, domain.User, string) error {
	return nil
}
func (repository *otpRepository) MarkVerified(context.Context, int) error {
	repository.marked = true
	return nil
}
func (repository *otpRepository) MarkVerifiedWithSession(context.Context, int, domain.RefreshSession) error {
	repository.marked = true
	return nil
}

type otpMemoryStore struct{ values map[string]string }

func (store *otpMemoryStore) Put(_ context.Context, purpose, email, code string, _ time.Duration) error {
	store.values[purpose+":"+strings.ToLower(email)] = code
	return nil
}
func (store *otpMemoryStore) Verify(_ context.Context, purpose, email, code string) error {
	key := purpose + ":" + strings.ToLower(email)
	if store.values[key] != code {
		return domain.ErrInvalidOTP
	}
	return nil
}

func (store *otpMemoryStore) Consume(_ context.Context, purpose, email, code string) error {
	key := purpose + ":" + strings.ToLower(email)
	if store.values[key] != code {
		return domain.ErrInvalidOTP
	}
	delete(store.values, key)
	return nil
}

func (store *otpMemoryStore) Delete(_ context.Context, purpose, email string) error {
	delete(store.values, purpose+":"+strings.ToLower(email))
	return nil
}

type otpGateway struct{ sent string }

func (gateway *otpGateway) Send(_ context.Context, _, code string) error {
	gateway.sent = code
	return nil
}

type otpIssuer struct{}

func (otpIssuer) Issue(subject string) (string, error) { return "token:" + subject, nil }
func (otpIssuer) IssueWithRole(subject, _ string) (string, error) {
	return "token:" + subject, nil
}

func TestPassengerOTPVerifiesAndConsumesCode(t *testing.T) {
	repository := &otpRepository{account: domain.User{ID: 7, Email: "passenger@example.test", Role: domain.Passenger}}
	store := &otpMemoryStore{values: map[string]string{}}
	gateway := &otpGateway{}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    store,
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	if err := service.RequestVerification(context.Background(), repository.account.Email); err != nil {
		t.Fatalf("request verification: %v", err)
	}
	account, token, err := service.VerifyPassenger(context.Background(), repository.account.Email, gateway.sent)
	if err != nil || token != "token:7" || !repository.marked || !account.IsVerified {
		t.Fatalf("verify result = %#v, %q, marked=%t, err=%v", account, token, repository.marked, err)
	}
	_, _, err = service.VerifyPassenger(
		context.Background(),
		repository.account.Email,
		gateway.sent,
	)
	if !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("expected consumed otp to fail, got %v", err)
	}
}

func TestDriverCannotUsePassengerVerificationOTP(t *testing.T) {
	repository := &otpRepository{account: domain.User{ID: 8, Email: "driver@example.test", Role: domain.Driver}}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    &otpMemoryStore{values: map[string]string{}},
		Gateway:  &otpGateway{},
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})
	_, _, err := service.VerifyPassenger(
		context.Background(),
		repository.account.Email,
		"123456",
	)
	if !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("expected passenger-only verification to reject driver, got %v", err)
	}
}

func TestPasswordResetIsScopedToTheAccountRole(t *testing.T) {
	repository := &otpRepository{account: domain.User{ID: 8, Email: "driver@example.test", Role: domain.Driver}}
	store := &otpMemoryStore{values: map[string]string{}}
	gateway := &otpGateway{}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    store,
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	err := service.RequestPasswordReset(
		context.Background(),
		repository.account.Email,
	)
	if err != nil {
		t.Fatalf("expected silent success for enumeration protection, got %v", err)
	}
	if gateway.sent != "" {
		t.Fatal("expected no OTP code sent when role does not match")
	}

	err = service.RequestPasswordResetForRole(
		context.Background(),
		repository.account.Email,
		domain.Driver,
	)
	if err != nil {
		t.Fatalf("driver reset request failed: %v", err)
	}
	if gateway.sent == "" {
		t.Fatal("expected OTP code sent for matching role")
	}
}

func TestRequestVerificationAntiEnumeration(t *testing.T) {
	repository := &otpRepository{account: domain.User{}}
	gateway := &otpGateway{}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    &otpMemoryStore{values: map[string]string{}},
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})
	err := service.RequestVerification(context.Background(), "nonexistent@example.test")
	if err != nil {
		t.Fatalf("expected nil for non-existent account, got %v", err)
	}
	if gateway.sent != "" {
		t.Fatal("expected no OTP sent for non-existent account")
	}

	// Driver accounts should also return nil to prevent role enumeration
	repository.account = domain.User{ID: 10, Email: "driver@example.test", Role: domain.Driver, AccountStatus: "active"}
	err = service.RequestVerification(context.Background(), "driver@example.test")
	if err != nil {
		t.Fatalf("expected nil for driver account, got %v", err)
	}
	if gateway.sent != "" {
		t.Fatal("expected no OTP sent for driver account")
	}
}

func TestSuspendedPassengerCannotUseVerificationOTP(t *testing.T) {
	repository := &otpRepository{account: domain.User{
		ID: 7, Email: "p@example.test", Role: domain.Passenger, AccountStatus: "suspended",
	}}
	gateway := &otpGateway{}
	store := &otpMemoryStore{values: map[string]string{}}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    store,
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	if err := service.RequestVerification(context.Background(), "p@example.test"); err != nil {
		t.Fatalf("RequestVerification() error = %v, want nil", err)
	}
	if gateway.sent != "" {
		t.Fatal("verification code was sent to a suspended account")
	}

	// A code issued before the suspension must not yield credentials.
	store.values["verification:p@example.test"] = "123456"
	_, token, err := service.VerifyPassenger(context.Background(), "p@example.test", "123456")
	if !errors.Is(err, domain.ErrAccountSuspended) || token != "" {
		t.Fatalf("VerifyPassenger() = token %q, error %v; want suspended error", token, err)
	}
	if repository.marked {
		t.Fatal("suspended account was marked verified")
	}
}

func TestSuspendedAccountCannotRequestOrResetPassword(t *testing.T) {
	repository := &otpRepository{account: domain.User{
		ID: 8, Email: "driver@example.test", Role: domain.Driver, AccountStatus: "suspended", PasswordHash: "$2a$12$somehash",
	}}
	gateway := &otpGateway{}
	store := &otpMemoryStore{values: map[string]string{}}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    store,
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	err := service.RequestPasswordResetForRole(context.Background(), "driver@example.test", domain.Driver)
	if err != nil {
		t.Fatalf("RequestPasswordResetForRole() error = %v, want nil", err)
	}
	if gateway.sent != "" {
		t.Fatal("reset code was sent to a suspended driver account")
	}

	err = service.ResetPasswordForRole(context.Background(), "driver@example.test", "123456", "new-secret-8", domain.Driver)
	if !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("ResetPasswordForRole() error = %v, want generic invalid code", err)
	}
}

func TestPasswordResetCodeRequiresTheOriginalCredentialState(t *testing.T) {
	ctx := t.Context()
	account := domain.User{ID: 8, Email: "passenger@example.test", Role: domain.Passenger, PasswordHash: "original-hash"}
	repo := &otpRepository{account: account}
	gateway := &otpGateway{}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:   repo,
		Store:   &otpMemoryStore{values: map[string]string{}},
		Gateway: gateway,
	})
	if err := service.RequestPasswordReset(ctx, account.Email); err != nil {
		t.Fatalf("request password reset: %v", err)
	}
	if err := service.VerifyPasswordResetOTP(ctx, account.Email, gateway.sent); err != nil {
		t.Fatalf("verify code for original account: %v", err)
	}

	repo.account.PasswordHash = "replacement-hash"
	if err := service.ResetPassword(ctx, account.Email, gateway.sent, "synthetic-new-password"); !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("reset after credential change: %v, want invalid code", err)
	}
	repo.account = account
	repo.account.ID++
	if err := service.VerifyPasswordResetOTP(ctx, account.Email, gateway.sent); !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("verify code for different account: %v, want invalid code", err)
	}
}

func TestCryptographicOTPGeneration(t *testing.T) {
	for range 100 {
		code, err := authapp.GenerateOTP()
		if err != nil {
			t.Fatalf("generateOTP() error = %v", err)
		}
		if len(code) != 6 {
			t.Fatalf("generateOTP() len = %d (%q), want 6", len(code), code)
		}
		for _, c := range code {
			if c < '0' || c > '9' {
				t.Fatalf("generateOTP() non-digit character %q in code %q", c, code)
			}
		}
	}
}

func (repository *otpRepository) UpgradePasswordHash(_ context.Context, id int, expectedHash, passwordHash string) (bool, error) {
	return false, nil
}

func TestVerifyPassengerAndResetPasswordRequireNonEmptyOTPCode(t *testing.T) {
	repository := &otpRepository{account: domain.User{
		ID: 7, Email: "passenger@example.test", Role: domain.Passenger, PasswordHash: "$2a$12$somehash",
	}}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    &otpMemoryStore{values: map[string]string{}},
		Gateway:  &otpGateway{},
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	if _, _, err := service.VerifyPassenger(context.Background(), "passenger@example.test", "   "); !errors.Is(err, domain.ErrOTPRequired) {
		t.Fatalf("VerifyPassenger(blank code) error = %v, want ErrOTPRequired", err)
	}
	if err := service.ResetPasswordForRole(context.Background(), "passenger@example.test", "   ", "new-secret-8", domain.Passenger); !errors.Is(err, domain.ErrOTPRequired) {
		t.Fatalf("ResetPasswordForRole(blank code) error = %v, want ErrOTPRequired", err)
	}
}

func TestVerifiedPassengerCannotRequestOrUseVerificationOTP(t *testing.T) {
	repository := &otpRepository{account: domain.User{
		ID:            7,
		Email:         "verified@example.test",
		Role:          domain.Passenger,
		IsVerified:    true,
		AccountStatus: "active",
	}}
	store := &otpMemoryStore{values: map[string]string{}}
	gateway := &otpGateway{}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    store,
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	if err := service.RequestVerification(context.Background(), repository.account.Email); err != nil {
		t.Fatalf("RequestVerification() error = %v, want nil", err)
	}
	if gateway.sent != "" {
		t.Fatalf("verification code %q was sent to an already-verified passenger", gateway.sent)
	}

	// Even if a verification OTP existed, VerifyPassenger must never issue tokens for an already-verified account.
	store.values["verification:verified@example.test"] = "123456"
	_, token, err := service.VerifyPassenger(context.Background(), repository.account.Email, "123456")
	if !errors.Is(err, domain.ErrInvalidOTP) || token != "" {
		t.Fatalf("VerifyPassenger() = (%q, %v), want empty token and ErrInvalidOTP", token, err)
	}
	if repository.marked {
		t.Fatal("MarkVerified should not be called for an already-verified passenger")
	}
}

type failingFindUserStore struct {
	otpRepository
	findErr error
}

func (store *failingFindUserStore) FindByEmail(context.Context, string) (domain.User, error) {
	return domain.User{}, store.findErr
}

func TestResetPasswordDoesNotEnumerateAccountsWithoutValidOTP(t *testing.T) {
	tests := []struct {
		name    string
		account domain.User
		findErr error
		role    domain.Role
	}{
		{
			name:    "unknown account",
			findErr: domain.ErrUserNotFound,
			role:    domain.Passenger,
		},
		{
			name:    "wrong role",
			account: domain.User{ID: 8, Email: "user@example.test", Role: domain.Driver, AccountStatus: "active"},
			role:    domain.Passenger,
		},
		{
			name:    "suspended account with invalid code",
			account: domain.User{ID: 9, Email: "user@example.test", Role: domain.Passenger, AccountStatus: "suspended"},
			role:    domain.Passenger,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			var users authapp.VerifiedUserStore
			if tc.findErr != nil {
				users = &failingFindUserStore{findErr: tc.findErr}
			} else {
				users = &otpRepository{account: tc.account}
			}
			service := authapp.NewOTPService(authapp.OTPDependencies{
				Users:    users,
				Store:    &otpMemoryStore{values: map[string]string{}},
				Gateway:  &otpGateway{},
				Tokens:   otpIssuer{},
				Sessions: newTestRefreshSessionStore(),
			})

			err := service.ResetPasswordForRole(context.Background(), "user@example.test", "000000", "new-secret-8", tc.role)
			if !errors.Is(err, domain.ErrInvalidOTP) {
				t.Fatalf("ResetPasswordForRole() error = %v, want ErrInvalidOTP", err)
			}
		})
	}

	// Non-not-found DB failures must propagate as ErrOTPUnavailable rather than silent success.
	dbErrService := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    &failingFindUserStore{findErr: errors.New("connection refused")},
		Store:    &otpMemoryStore{values: map[string]string{}},
		Gateway:  &otpGateway{},
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})
	if err := dbErrService.RequestPasswordResetForRole(context.Background(), "user@example.test", domain.Passenger); !errors.Is(err, domain.ErrOTPUnavailable) {
		t.Fatalf("RequestPasswordResetForRole(db error) = %v, want ErrOTPUnavailable", err)
	}
}

func TestPasswordResetRejectsMalformedEmailAndVerifiesCodeWithoutConsuming(t *testing.T) {
	repository := &otpRepository{account: domain.User{
		ID:            11,
		Email:         "passenger@example.test",
		Role:          domain.Passenger,
		AccountStatus: "active",
		PasswordHash:  "$2a$12$somehash",
	}}
	store := &otpMemoryStore{values: map[string]string{}}
	gateway := &otpGateway{}
	service := authapp.NewOTPService(authapp.OTPDependencies{
		Users:    repository,
		Store:    store,
		Gateway:  gateway,
		Tokens:   otpIssuer{},
		Sessions: newTestRefreshSessionStore(),
	})

	for _, badEmail := range []string{"", "not-an-email", "user@localhost", "user@domain."} {
		if err := service.RequestPasswordResetForRole(context.Background(), badEmail, domain.Passenger); !errors.Is(err, domain.ErrInvalidEmail) {
			t.Fatalf("RequestPasswordResetForRole(%q) = %v, want ErrInvalidEmail", badEmail, err)
		}
		if err := service.VerifyPasswordResetOTPForRole(context.Background(), badEmail, "123456", domain.Passenger); !errors.Is(err, domain.ErrInvalidEmail) {
			t.Fatalf("VerifyPasswordResetOTPForRole(%q) = %v, want ErrInvalidEmail", badEmail, err)
		}
	}

	if err := service.RequestPasswordResetForRole(context.Background(), "passenger@example.test", domain.Passenger); err != nil {
		t.Fatalf("RequestPasswordResetForRole(valid) = %v, want nil", err)
	}
	if err := service.VerifyPasswordResetOTPForRole(context.Background(), "passenger@example.test", "000000", domain.Passenger); !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("VerifyPasswordResetOTPForRole(wrong code) = %v, want ErrInvalidOTP", err)
	}
	if err := service.VerifyPasswordResetOTPForRole(context.Background(), "passenger@example.test", gateway.sent, domain.Passenger); err != nil {
		t.Fatalf("VerifyPasswordResetOTPForRole(valid code) = %v, want nil", err)
	}
	if err := service.ResetPasswordForRole(context.Background(), "passenger@example.test", gateway.sent, "new-secret-8", domain.Passenger); err != nil {
		t.Fatalf("ResetPasswordForRole(after verify) = %v, want nil", err)
	}
}
