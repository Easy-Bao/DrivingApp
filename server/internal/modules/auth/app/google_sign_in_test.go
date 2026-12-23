package app_test

import (
	"context"
	"errors"
	"testing"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type googleVerifierStub struct {
	identity domain.GoogleIdentity
	err      error
}

func (stub googleVerifierStub) Verify(context.Context, string) (domain.GoogleIdentity, error) {
	return stub.identity, stub.err
}

type googleUserRepository struct {
	existing   domain.User
	created    *domain.User
	marked     bool
	phoneTaken bool
}

func (repository *googleUserRepository) Create(_ context.Context, user domain.User) (domain.User, error) {
	return user, nil
}
func (repository *googleUserRepository) CreateWithSession(_ context.Context, user domain.User, _ domain.RefreshSession) (domain.User, error) {
	user.ID = 77
	repository.created = &user
	return user, nil
}
func (repository *googleUserRepository) ReplaceUnverifiedDriverWithSession(context.Context, int, domain.User, domain.RefreshSession) (domain.User, error) {
	return domain.User{}, errors.New("unexpected replace")
}
func (repository *googleUserRepository) FindByEmail(context.Context, string) (domain.User, error) {
	if repository.existing.ID == 0 {
		return domain.User{}, domain.ErrUserNotFound
	}
	return repository.existing, nil
}
func (repository *googleUserRepository) FindByID(context.Context, int) (domain.User, error) {
	return repository.existing, nil
}
func (repository *googleUserRepository) UpdatePasswordAndRevokeSessions(context.Context, domain.User, string) error {
	return nil
}
func (repository *googleUserRepository) UpgradePasswordHash(context.Context, int, string, string) (bool, error) {
	return false, nil
}
func (repository *googleUserRepository) MarkVerified(context.Context, int) error {
	repository.marked = true
	return nil
}
func (repository *googleUserRepository) MarkVerifiedWithSession(context.Context, int, domain.RefreshSession) error {
	return nil
}
func (repository *googleUserRepository) PhoneTakenByAnotherUser(context.Context, string, int) (bool, error) {
	return repository.phoneTaken, nil
}
func (repository *googleUserRepository) DriverHasUploadedDocuments(context.Context, int) (bool, error) {
	return false, nil
}

func newGoogleService(repository *googleUserRepository, identity domain.GoogleIdentity) *authapp.GoogleSignInService {
	return authapp.NewGoogleSignInService(authapp.GoogleSignInDependencies{
		Verifier: googleVerifierStub{identity: identity},
		Users:    repository,
		Tokens:   security.NewTokenManager("google-sign-in-test-secret"),
		Sessions: newTestRefreshSessionStore(),
	})
}

func verifiedIdentity() domain.GoogleIdentity {
	return domain.GoogleIdentity{Subject: "1", Email: "Ana@Example.com", EmailVerified: true, Name: "Ana Cruz"}
}

func TestGoogleSignInReturnsSessionForExistingAccount(t *testing.T) {
	repository := &googleUserRepository{existing: domain.User{ID: 5, Email: "ana@example.com", Role: domain.Passenger}}
	result, err := newGoogleService(repository, verifiedIdentity()).SignIn(context.Background(), authapp.GoogleSignInInput{
		IDToken: "token", Role: domain.Passenger,
	})
	if err != nil {
		t.Fatalf("SignIn() error = %v", err)
	}
	if result.NeedsProfile || result.Account.ID != 5 || result.Tokens.AccessToken == "" || result.Tokens.RefreshToken == "" {
		t.Fatalf("result = %+v", result)
	}
	if !repository.marked || !result.Account.IsVerified {
		t.Fatal("an unverified passenger must be verified by the Google email")
	}
}

func TestGoogleSignInAsksNewUsersForTheirDetails(t *testing.T) {
	repository := &googleUserRepository{}
	result, err := newGoogleService(repository, verifiedIdentity()).SignIn(context.Background(), authapp.GoogleSignInInput{
		IDToken: "token", Role: domain.Driver,
	})
	if err != nil || !result.NeedsProfile || result.Email != "ana@example.com" || result.Name != "Ana Cruz" {
		t.Fatalf("SignIn() = %+v, %v", result, err)
	}
	if repository.created != nil {
		t.Fatal("no account may be created before the details are given")
	}
}

func TestGoogleSignInCreatesPassengerWithoutPassword(t *testing.T) {
	repository := &googleUserRepository{}
	result, err := newGoogleService(repository, verifiedIdentity()).SignIn(context.Background(), authapp.GoogleSignInInput{
		IDToken: "token", Role: domain.Passenger, Phone: "+639171234567",
	})
	if err != nil || result.Account.ID != 77 || result.Tokens.RefreshToken == "" {
		t.Fatalf("SignIn() = %+v, %v", result, err)
	}
	created := repository.created
	if created.Email != "ana@example.com" || created.Name != "Ana Cruz" || created.PasswordHash != "" ||
		!created.IsVerified || created.Role != domain.Passenger {
		t.Fatalf("created = %+v", created)
	}
}

func TestGoogleSignInCreatesUnverifiedDriverWithVehicle(t *testing.T) {
	repository := &googleUserRepository{}
	_, err := newGoogleService(repository, verifiedIdentity()).SignIn(context.Background(), authapp.GoogleSignInInput{
		IDToken: "token", Role: domain.Driver, Name: "Juan D. Cruz", Phone: "+639171234567", VehicleType: "Tricycle", PlateNumber: "ABC 123",
	})
	if err != nil {
		t.Fatalf("SignIn() error = %v", err)
	}
	created := repository.created
	if created.IsVerified || created.Name != "Juan D. Cruz" || created.VehicleType != "Tricycle" || created.PlateNumber != "ABC 123" {
		t.Fatalf("created = %+v", created)
	}
}

func TestGoogleSignInRejectsInvalidRequests(t *testing.T) {
	cases := map[string]struct {
		repository *googleUserRepository
		identity   domain.GoogleIdentity
		input      authapp.GoogleSignInInput
		want       error
	}{
		"unverified email": {
			repository: &googleUserRepository{},
			identity:   domain.GoogleIdentity{Email: "ana@example.com"},
			input:      authapp.GoogleSignInInput{Role: domain.Passenger},
			want:       domain.ErrInvalidGoogleToken,
		},
		"admin role": {
			repository: &googleUserRepository{},
			identity:   verifiedIdentity(),
			input:      authapp.GoogleSignInInput{Role: domain.Admin},
			want:       domain.ErrInvalidRole,
		},
		"other app": {
			repository: &googleUserRepository{existing: domain.User{ID: 5, Role: domain.Driver}},
			identity:   verifiedIdentity(),
			input:      authapp.GoogleSignInInput{Role: domain.Passenger},
			want:       domain.ErrAccountRoleMismatch,
		},
		"suspended": {
			repository: &googleUserRepository{existing: domain.User{ID: 5, Role: domain.Passenger, AccountStatus: "suspended"}},
			identity:   verifiedIdentity(),
			input:      authapp.GoogleSignInInput{Role: domain.Passenger},
			want:       domain.ErrAccountSuspended,
		},
		"bad phone": {
			repository: &googleUserRepository{},
			identity:   verifiedIdentity(),
			input:      authapp.GoogleSignInInput{Role: domain.Passenger, Phone: "0917"},
			want:       domain.ErrInvalidProfile,
		},
		"driver without vehicle": {
			repository: &googleUserRepository{},
			identity:   verifiedIdentity(),
			input:      authapp.GoogleSignInInput{Role: domain.Driver, Phone: "+639171234567"},
			want:       domain.ErrInvalidProfile,
		},
		"phone taken": {
			repository: &googleUserRepository{phoneTaken: true},
			identity:   verifiedIdentity(),
			input:      authapp.GoogleSignInInput{Role: domain.Passenger, Phone: "+639171234567"},
			want:       domain.ErrAccountConflict,
		},
	}
	for name, input := range cases {
		t.Run(name, func(t *testing.T) {
			_, err := newGoogleService(input.repository, input.identity).SignIn(context.Background(), input.input)
			if !errors.Is(err, input.want) {
				t.Fatalf("SignIn() error = %v, want %v", err, input.want)
			}
			if input.repository.created != nil {
				t.Fatal("no account may be created")
			}
		})
	}
}

func TestGoogleSignInWithoutVerifierIsUnavailable(t *testing.T) {
	_, err := authapp.NewGoogleSignInService(authapp.GoogleSignInDependencies{}).SignIn(context.Background(), authapp.GoogleSignInInput{})
	if !errors.Is(err, domain.ErrGoogleSignInUnavailable) {
		t.Fatalf("SignIn() error = %v", err)
	}
}
