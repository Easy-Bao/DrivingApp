package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

func TestPassengerRegistrationCreatesAccountOnlyAfterOTP(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &otpGateway{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	registration, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "passenger@example.test", Phone: "+639171234511", Name: "Passenger", Password: "secret-8",
	})
	if err != nil {
		t.Fatalf("register passenger: %v", err)
	}
	if registration.Email != "passenger@example.test" {
		t.Fatalf("pending email = %q", registration.Email)
	}
	if len(repository.users) != 0 {
		t.Fatal("unverified registration must not create a database user")
	}

	account, token, err := service.VerifyPassenger(context.Background(), registration.Email, gateway.sent)
	if err != nil {
		t.Fatalf("verify passenger: %v", err)
	}
	if account.ID != 1 || !account.IsVerified || token != "token:1" {
		t.Fatalf("verified account = %#v, token = %q", account, token)
	}
	_, err = pending.Get(
		context.Background(),
		registration.Email,
	)
	if !errors.Is(err, domain.ErrPendingRegistrationNotFound) {
		t.Fatalf("pending registration should be deleted, got %v", err)
	}
}

func TestRetryingUnverifiedPassengerRegistrationReplacesPendingData(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &otpGateway{}
	code := "111111"
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
			GenerateCode: func() (string, error) {
				return code, nil
			},
		},
		authapp.WithPendingRegistration(pending, register),
	)

	_, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "passenger@example.test", Phone: "+639171234512", Name: "First", Password: "first-password",
	})
	if err != nil {
		t.Fatalf("first registration: %v", err)
	}
	firstCode := gateway.sent
	code = "222222"
	_, err = service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: " PASSENGER@example.test ", Phone: "+639171234512", Name: "Second", Password: "second-password",
	})
	if err != nil {
		t.Fatalf("retry registration: %v", err)
	}

	stored, err := pending.Get(context.Background(), "passenger@example.test")
	if err != nil {
		t.Fatalf("get pending registration: %v", err)
	}
	if stored.Name != "Second" {
		t.Fatal("pending registration was not replaced")
	}
	if _, _, err := service.VerifyPassenger(t.Context(), stored.Email, firstCode); !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("verify replacement with previous code: %v, want invalid OTP", err)
	}
	if len(repository.users) != 0 {
		t.Fatal("retrying an unverified registration must not create a database user")
	}
	account, _, err := service.VerifyPassenger(t.Context(), stored.Email, gateway.sent)
	if err != nil || account.Name != "Second" {
		t.Fatalf("verify replacement with matching code: %v", err)
	}
}

func TestPassengerVerificationSucceedsWhenPendingCleanupFails(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{deleteErr: errors.New("temporary cleanup failure")}
	gateway := &otpGateway{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	registration, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "cleanup@example.test", Phone: "+639171234512", Name: "Passenger", Password: "secret-8",
	})
	if err != nil {
		t.Fatalf("register passenger: %v", err)
	}

	account, token, err := service.VerifyPassenger(context.Background(), registration.Email, gateway.sent)
	if err != nil {
		t.Fatalf("verify passenger after cleanup failure: %v", err)
	}
	if account.ID != 1 || token != "token:1" {
		t.Fatalf("verified account = %#v, token = %q", account, token)
	}
}

func TestPassengerRegistrationRejectsVerifiedEmail(t *testing.T) {
	repository := newPendingUserRepository()
	repository.users["passenger@example.test"] = domain.User{
		ID: 1, Email: "passenger@example.test", Role: domain.Passenger, IsVerified: true,
	}
	pending := &pendingRegistrationStore{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  &otpGateway{},
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	if _, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "passenger@example.test", Phone: "+639171234513", Name: "Passenger", Password: "secret-8",
	}); !errors.Is(err, domain.ErrEmailTaken) {
		t.Fatalf("expected verified email conflict, got %v", err)
	}
}

type failingOTPGateway struct {
	sent string
	err  error
}

func (gateway *failingOTPGateway) Send(_ context.Context, _, code string) error {
	if gateway.err != nil {
		return gateway.err
	}
	gateway.sent = code
	return nil
}

func TestFailedPassengerRegistrationDoesNotReplacePendingAttempt(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &failingOTPGateway{}
	store := &otpMemoryStore{values: map[string]string{}}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	codes := []string{"111111", "222222", "333333"}
	codeIndex := 0
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    store,
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
			GenerateCode: func() (string, error) {
				c := codes[codeIndex]
				codeIndex++
				return c, nil
			},
		},
		authapp.WithPendingRegistration(pending, register),
	)

	if _, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "alice@example.test", Phone: "+639171234511", Name: "Alice", Password: "alice-password",
	}); err != nil {
		t.Fatalf("initial registration: %v", err)
	}
	gateway.err = errors.New("smtp unavailable")
	_, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "alice@example.test", Phone: "+639171234599", Name: "Replacement", Password: "replacement-password",
	})
	if !errors.Is(err, domain.ErrOTPUnavailable) {
		t.Fatalf("failed retry error = %v, want ErrOTPUnavailable", err)
	}

	stored, err := pending.Get(context.Background(), "alice@example.test")
	if err != nil {
		t.Fatalf("pending registration was lost: %v", err)
	}
	if stored.Name != "Alice" {
		t.Fatalf("stored pending name = %q, want unchanged", stored.Name)
	}
	if _, _, err := service.VerifyPassenger(t.Context(), stored.Email, codes[1]); !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("expected undelivered OTP to be invalidated, got %v", err)
	}
	gateway.err = nil
	if err := service.RequestVerification(t.Context(), stored.Email); err != nil {
		t.Fatalf("request new code: %v", err)
	}
	account, _, err := service.VerifyPassenger(t.Context(), stored.Email, gateway.sent)
	if err != nil || account.Name != "Alice" {
		t.Fatalf("verify prior registration after resend: %v", err)
	}
}

func TestRequestVerificationRefreshesPendingRegistrationTTL(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &otpGateway{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	if _, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "pending@example.test", Phone: "+639171234514", Name: "Pending", Password: "secret-8",
	}); err != nil {
		t.Fatalf("register passenger: %v", err)
	}
	beforePuts := pending.putCount
	if err := service.RequestVerification(context.Background(), "pending@example.test"); err != nil {
		t.Fatalf("RequestVerification() error = %v", err)
	}
	if pending.putCount != beforePuts || pending.refreshCount != 1 {
		t.Fatalf("resend must refresh the TTL without rewriting the pending record")
	}
}

func TestRegisterPassengerRejectsSuspendedUnverifiedAccount(t *testing.T) {
	repository := newPendingUserRepository()
	repository.users["suspended@example.test"] = domain.User{
		ID:            2,
		Email:         "suspended@example.test",
		Role:          domain.Passenger,
		IsVerified:    false,
		AccountStatus: "suspended",
	}
	gateway := &otpGateway{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(&pendingRegistrationStore{}, register),
	)

	if _, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "suspended@example.test", Phone: "+639171234515", Name: "Suspended", Password: "secret-8",
	}); !errors.Is(err, domain.ErrEmailTaken) {
		t.Fatalf("expected ErrEmailTaken for suspended unverified account, got %v", err)
	}
	if gateway.sent != "" {
		t.Fatal("verification OTP should not be sent for a suspended account")
	}
}

type pendingUserRepository struct {
	users                map[string]domain.User
	sessions             []domain.RefreshSession
	next                 int
	createWithSessionErr error
	replaceErr           error
	replaced             []int
	driversWithDocs      map[int]bool
}

func newPendingUserRepository() *pendingUserRepository {
	return &pendingUserRepository{
		users:           map[string]domain.User{},
		driversWithDocs: map[int]bool{},
	}
}

func (repository *pendingUserRepository) Create(_ context.Context, account domain.User) (domain.User, error) {
	repository.next++
	account.ID = repository.next
	repository.users[account.Email] = account
	return account, nil
}

func (repository *pendingUserRepository) CreateWithSession(
	ctx context.Context,
	account domain.User,
	session domain.RefreshSession,
) (domain.User, error) {
	if repository.createWithSessionErr != nil {
		return domain.User{}, repository.createWithSessionErr
	}
	created, err := repository.Create(ctx, account)
	if err != nil {
		return domain.User{}, err
	}
	session.UserID = created.ID
	repository.sessions = append(repository.sessions, session)
	return created, nil
}

func (repository *pendingUserRepository) ReplaceUnverifiedDriverWithSession(
	ctx context.Context,
	staleUserID int,
	account domain.User,
	session domain.RefreshSession,
) (domain.User, error) {
	if repository.replaceErr != nil {
		return domain.User{}, repository.replaceErr
	}
	stale, ok := repository.users[account.Email]
	if !ok || stale.ID != staleUserID || stale.Role != domain.Driver || stale.IsVerified {
		return domain.User{}, domain.ErrAccountConflict
	}
	delete(repository.users, account.Email)
	repository.replaced = append(repository.replaced, staleUserID)
	return repository.CreateWithSession(ctx, account, session)
}

func (repository *pendingUserRepository) FindByEmail(_ context.Context, email string) (domain.User, error) {
	account, ok := repository.users[email]
	if !ok {
		return domain.User{}, domain.ErrUserNotFound
	}
	return account, nil
}

func (repository *pendingUserRepository) FindByID(_ context.Context, id int) (domain.User, error) {
	for _, account := range repository.users {
		if account.ID == id {
			return account, nil
		}
	}
	return domain.User{}, domain.ErrUserNotFound
}

func (repository *pendingUserRepository) UpdatePasswordAndRevokeSessions(_ context.Context, expected domain.User, passwordHash string) error {
	for email, account := range repository.users {
		if account.ID == expected.ID {
			account.PasswordHash = passwordHash
			repository.users[email] = account
		}
	}
	return nil
}

func (repository *pendingUserRepository) MarkVerified(_ context.Context, id int) error {
	for email, account := range repository.users {
		if account.ID == id {
			account.IsVerified = true
			repository.users[email] = account
		}
	}
	return nil
}

func (repository *pendingUserRepository) MarkVerifiedWithSession(
	ctx context.Context,
	id int,
	session domain.RefreshSession,
) error {
	if repository.createWithSessionErr != nil {
		return repository.createWithSessionErr
	}
	if err := repository.MarkVerified(ctx, id); err != nil {
		return err
	}
	session.UserID = id
	repository.sessions = append(repository.sessions, session)
	return nil
}

type pendingRegistrationStore struct {
	registration *domain.PendingRegistration
	deleteErr    error
	putCount     int
	refreshCount int
}

func (store *pendingRegistrationStore) Put(
	_ context.Context,
	registration domain.PendingRegistration,
	_ time.Duration,
) error {
	copy := registration
	store.registration = &copy
	store.putCount++
	return nil
}

func (store *pendingRegistrationStore) Get(_ context.Context, email string) (domain.PendingRegistration, error) {
	if store.registration == nil || store.registration.Email != email {
		return domain.PendingRegistration{}, domain.ErrPendingRegistrationNotFound
	}
	return *store.registration, nil
}

func (store *pendingRegistrationStore) RefreshTTL(_ context.Context, email string, _ time.Duration) error {
	if store.registration == nil || store.registration.Email != email {
		return domain.ErrPendingRegistrationNotFound
	}
	store.refreshCount++
	return nil
}

func (store *pendingRegistrationStore) Delete(_ context.Context, _ string) error {
	if store.deleteErr != nil {
		return store.deleteErr
	}
	store.registration = nil
	return nil
}

func (repository *pendingUserRepository) UpgradePasswordHash(_ context.Context, id int, expectedHash, passwordHash string) (bool, error) {
	return false, nil
}

func (repository *pendingUserRepository) PhoneTakenByAnotherUser(
	_ context.Context,
	phone string,
	excludeUserID int,
) (bool, error) {
	for _, account := range repository.users {
		if account.Phone == phone && account.ID != excludeUserID {
			return true, nil
		}
	}
	return false, nil
}

func (repository *pendingUserRepository) DriverHasUploadedDocuments(
	_ context.Context,
	driverID int,
) (bool, error) {
	return repository.driversWithDocs[driverID], nil
}

func TestVerifyPassengerSessionPreservesPendingWhenSessionFails(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &otpGateway{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	registration, err := service.RegisterPassenger(context.Background(), authapp.RegisterInput{
		Email: "atomic@example.test", Phone: "+639171234514", Name: "Passenger", Password: "secret-8",
	})
	if err != nil {
		t.Fatalf("register passenger: %v", err)
	}
	repository.createWithSessionErr = domain.ErrRefreshSessionUnavailable

	_, _, err = service.VerifyPassengerSession(context.Background(), registration.Email, gateway.sent)
	if !errors.Is(err, domain.ErrRefreshSessionUnavailable) {
		t.Fatalf("VerifyPassengerSession() error = %v, want ErrRefreshSessionUnavailable", err)
	}
	if len(repository.users) != 0 {
		t.Fatalf("expected atomic rollback leaving 0 users, got %d", len(repository.users))
	}
	if _, pendingErr := pending.Get(context.Background(), registration.Email); pendingErr != nil {
		t.Fatalf("expected pending registration to remain preserved, got %v", pendingErr)
	}
}

func newDriverOTPService(t *testing.T) (*authapp.OTPService, *pendingUserRepository, *pendingRegistrationStore, *otpGateway) {
	t.Helper()
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &otpGateway{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)
	return service, repository, pending, gateway
}

func driverInput(email string) authapp.RegisterInput {
	return authapp.RegisterInput{
		Email:       email,
		Phone:       "+639171234521",
		Name:        "Juan D. Driver",
		Password:    "secret-8",
		VehicleType: "Tricycle",
		PlateNumber: "ABC 123",
	}
}

func TestDriverRegistrationCreatesAccountOnlyAfterOTP(t *testing.T) {
	service, repository, pending, gateway := newDriverOTPService(t)

	registration, err := service.RegisterDriver(t.Context(), driverInput("driver@example.test"))
	if err != nil {
		t.Fatalf("register driver: %v", err)
	}
	if registration.Role != domain.Driver || len(repository.users) != 0 {
		t.Fatalf("pending = %#v, users = %d; want a pending driver and no account", registration, len(repository.users))
	}

	account, tokens, err := service.VerifyDriverSession(t.Context(), registration.Email, gateway.sent)
	if err != nil {
		t.Fatalf("verify driver: %v", err)
	}
	if account.Role != domain.Driver || account.IsVerified ||
		account.VehicleType != "Tricycle" || account.PlateNumber != "ABC 123" {
		t.Fatalf("driver = %#v, want vehicle details and documents still to review", account)
	}
	if tokens.AccessToken == "" || tokens.RefreshToken == "" {
		t.Fatalf("tokens = %#v, want access and refresh tokens", tokens)
	}
	if _, err := pending.Get(t.Context(), registration.Email); !errors.Is(err, domain.ErrPendingRegistrationNotFound) {
		t.Fatalf("pending registration should be deleted, got %v", err)
	}
}

func TestDriverAndPassengerVerificationStayInTheirOwnRole(t *testing.T) {
	service, repository, _, gateway := newDriverOTPService(t)

	registration, err := service.RegisterDriver(t.Context(), driverInput("role@example.test"))
	if err != nil {
		t.Fatalf("register driver: %v", err)
	}
	code := gateway.sent
	if _, _, err := service.VerifyPassengerSession(t.Context(), registration.Email, code); !errors.Is(err, domain.ErrInvalidOTP) {
		t.Fatalf("passenger verify of a driver sign-up error = %v, want ErrInvalidOTP", err)
	}
	if len(repository.users) != 0 {
		t.Fatal("a passenger verify must not create the pending driver")
	}
	account, _, err := service.VerifyDriverSession(t.Context(), registration.Email, code)
	if err != nil || account.Role != domain.Driver {
		t.Fatalf("driver verify = %#v, %v; want the driver account", account, err)
	}
}

func TestDriverRegistrationRequiresVehicleDetails(t *testing.T) {
	service, repository, _, _ := newDriverOTPService(t)
	input := driverInput("novehicle@example.test")
	input.PlateNumber = " "

	if _, err := service.RegisterDriver(t.Context(), input); !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("register driver without plate error = %v, want ErrInvalidCredentials", err)
	}
	if len(repository.users) != 0 {
		t.Fatal("invalid driver registration must not create an account")
	}
}

func TestDriverVerificationResendKeepsPendingSignUp(t *testing.T) {
	service, _, _, gateway := newDriverOTPService(t)

	registration, err := service.RegisterDriver(t.Context(), driverInput("resend@example.test"))
	if err != nil {
		t.Fatalf("register driver: %v", err)
	}
	gateway.sent = ""
	if err := service.RequestVerificationFor(t.Context(), registration.Email, domain.Passenger); err != nil {
		t.Fatalf("passenger resend error = %v", err)
	}
	if gateway.sent != "" {
		t.Fatal("a passenger resend must not send a code for a driver sign-up")
	}
}

func TestVerifyDriverSessionPreservesPendingWhenSessionFails(t *testing.T) {
	service, repository, pending, gateway := newDriverOTPService(t)

	registration, err := service.RegisterDriver(t.Context(), driverInput("atomic-driver@example.test"))
	if err != nil {
		t.Fatalf("register driver: %v", err)
	}
	repository.createWithSessionErr = domain.ErrRefreshSessionUnavailable

	if _, _, err := service.VerifyDriverSession(t.Context(), registration.Email, gateway.sent); !errors.Is(err, domain.ErrRefreshSessionUnavailable) {
		t.Fatalf("VerifyDriverSession() error = %v, want ErrRefreshSessionUnavailable", err)
	}
	if len(repository.users) != 0 {
		t.Fatalf("expected atomic rollback leaving 0 users, got %d", len(repository.users))
	}
	if _, err := pending.Get(t.Context(), registration.Email); err != nil {
		t.Fatalf("expected pending driver registration to remain, got %v", err)
	}
}

func TestDriverSignUpReplacesNeverVerifiedDriverAfterOTP(t *testing.T) {
	service, repository, _, gateway := newDriverOTPService(t)
	repository.next = 50
	repository.users["stale@example.test"] = domain.User{
		ID:         50,
		Email:      "stale@example.test",
		Role:       domain.Driver,
		IsVerified: false,
	}

	registration, err := service.RegisterDriver(t.Context(), driverInput("stale@example.test"))
	if err != nil {
		t.Fatalf("register over a never-verified driver: %v", err)
	}
	if gateway.sent == "" {
		t.Fatal("a verification code should be sent")
	}
	if stale := repository.users["stale@example.test"]; stale.ID != 50 || len(repository.replaced) != 0 {
		t.Fatal("the old account must stay until the code is confirmed")
	}

	account, _, err := service.VerifyDriverSession(t.Context(), registration.Email, gateway.sent)
	if err != nil {
		t.Fatalf("verify driver: %v", err)
	}
	if len(repository.replaced) != 1 || repository.replaced[0] != 50 {
		t.Fatalf("replaced = %v, want the never-verified account 50", repository.replaced)
	}
	if account.ID == 50 || account.IsVerified || account.VehicleType != "Tricycle" {
		t.Fatalf("account = %#v, want a new driver awaiting document review", account)
	}
}

func TestDriverSignUpKeepsAccountsItMayNotReplace(t *testing.T) {
	cases := map[string]domain.User{
		"verified driver":             {ID: 7, Role: domain.Driver, IsVerified: true},
		"suspended unverified driver": {ID: 7, Role: domain.Driver, AccountStatus: "suspended"},
		"unverified passenger":        {ID: 7, Role: domain.Passenger},
	}
	for name, existing := range cases {
		t.Run(name, func(t *testing.T) {
			service, repository, _, gateway := newDriverOTPService(t)
			existing.Email = "taken@example.test"
			repository.users[existing.Email] = existing

			if _, err := service.RegisterDriver(t.Context(), driverInput(existing.Email)); !errors.Is(err, domain.ErrEmailTaken) {
				t.Fatalf("register driver error = %v, want ErrEmailTaken", err)
			}
			if gateway.sent != "" || len(repository.replaced) != 0 {
				t.Fatal("no code may be sent and nothing replaced")
			}
		})
	}
}

func TestDriverSignUpStopsWhenTheOldAccountHasHistory(t *testing.T) {
	service, repository, _, gateway := newDriverOTPService(t)
	repository.users["used@example.test"] = domain.User{
		ID:    9,
		Email: "used@example.test",
		Role:  domain.Driver,
	}
	repository.replaceErr = domain.ErrAccountConflict

	registration, err := service.RegisterDriver(t.Context(), driverInput("used@example.test"))
	if err != nil {
		t.Fatalf("register driver: %v", err)
	}
	if _, _, err := service.VerifyDriverSession(t.Context(), registration.Email, gateway.sent); !errors.Is(err, domain.ErrAccountConflict) {
		t.Fatalf("verify driver error = %v, want ErrAccountConflict", err)
	}
	if stale := repository.users["used@example.test"]; stale.ID != 9 {
		t.Fatal("an account with history must be kept")
	}
}

func TestDriverResendReachesSignUpOverNeverVerifiedDriver(t *testing.T) {
	service, repository, _, gateway := newDriverOTPService(t)
	repository.users["resend-stale@example.test"] = domain.User{
		ID:    11,
		Email: "resend-stale@example.test",
		Role:  domain.Driver,
	}
	registration, err := service.RegisterDriver(t.Context(), driverInput("resend-stale@example.test"))
	if err != nil {
		t.Fatalf("register driver: %v", err)
	}
	gateway.sent = ""

	if err := service.RequestVerificationFor(t.Context(), registration.Email, domain.Driver); err != nil {
		t.Fatalf("driver resend error = %v", err)
	}
	if gateway.sent == "" {
		t.Fatal("a driver resend should send a new code")
	}
}

func TestDriverRegistrationRejectsTakenPhoneBeforeSendingOTP(t *testing.T) {
	service, repository, _, gateway := newDriverOTPService(t)
	repository.users["existing@example.test"] = domain.User{
		ID:         12,
		Email:      "existing@example.test",
		Phone:      "+639171234521",
		Role:       domain.Passenger,
		IsVerified: true,
	}

	if _, err := service.RegisterDriver(t.Context(), driverInput("new-driver@example.test")); !errors.Is(err, domain.ErrAccountConflict) {
		t.Fatalf("register driver with taken phone error = %v, want ErrAccountConflict", err)
	}
	if gateway.sent != "" {
		t.Fatal("verification OTP should not be sent when the phone number is already registered")
	}
}

func TestDriverRegistrationRejectsUnverifiedDriverWithDocumentsBeforeSendingOTP(t *testing.T) {
	service, repository, _, gateway := newDriverOTPService(t)
	repository.users["uploaded@example.test"] = domain.User{
		ID:         15,
		Email:      "uploaded@example.test",
		Phone:      "+639171234521",
		Role:       domain.Driver,
		IsVerified: false,
	}
	repository.driversWithDocs[15] = true

	if _, err := service.RegisterDriver(t.Context(), driverInput("uploaded@example.test")); !errors.Is(err, domain.ErrAccountConflict) {
		t.Fatalf("register over driver with documents error = %v, want ErrAccountConflict", err)
	}
	if gateway.sent != "" {
		t.Fatal("verification OTP should not be sent when the prior unverified driver already uploaded documents")
	}
}
