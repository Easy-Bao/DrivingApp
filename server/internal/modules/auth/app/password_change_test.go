package app_test

import (
	"context"
	"errors"
	"testing"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type passwordChangeRepository struct {
	otpRepository
	updatedHash string
	updateErr   error
}

func (repository *passwordChangeRepository) UpdatePasswordAndRevokeSessions(
	_ context.Context,
	_ domain.User,
	passwordHash string,
) error {
	if repository.updateErr != nil {
		return repository.updateErr
	}
	repository.updatedHash = passwordHash
	return nil
}

type recordingRevoker struct{ subjects []string }

func (revoker *recordingRevoker) RevokeSubject(_ context.Context, subject string) error {
	revoker.subjects = append(revoker.subjects, subject)
	return nil
}

func newPasswordChangeService(t *testing.T, role domain.Role, status string) (*authapp.OTPService, *passwordChangeRepository, *recordingRevoker) {
	t.Helper()
	hash, err := security.HashPassword("current-password")
	if err != nil {
		t.Fatal(err)
	}
	repository := &passwordChangeRepository{account: domain.User{
		ID: 5, Email: "admin@example.test", Role: role, PasswordHash: hash,
		IsVerified: true, AccountStatus: status,
	}}
	revoker := &recordingRevoker{}
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  &otpGateway{},
			Tokens:   otpIssuer{},
			Sessions: newTestRefreshSessionStore(),
		},
		authapp.WithAccessRevoker(revoker),
	)
	return service, repository, revoker
}

func TestChangePasswordSignsOutEverySessionAndKeepsTheCallerSignedIn(t *testing.T) {
	service, repository, revoker := newPasswordChangeService(t, domain.Admin, "active")

	account, tokens, err := service.ChangePassword(context.Background(), 5, "current-password", "a-new-password")

	if err != nil {
		t.Fatalf("ChangePassword() error = %v", err)
	}
	if repository.updatedHash == "" || !security.VerifyPassword(repository.updatedHash, "a-new-password") {
		t.Fatal("the new password was not stored")
	}
	if len(revoker.subjects) != 1 || revoker.subjects[0] != "5" {
		t.Fatalf("revoked subjects = %v, want [5]", revoker.subjects)
	}
	if account.ID != 5 || tokens.AccessToken == "" || tokens.RefreshToken == "" {
		t.Fatalf("account %d, tokens %#v; want a fresh session", account.ID, tokens)
	}
}

func TestChangePasswordRefusesBadRequests(t *testing.T) {
	cases := map[string]struct {
		role    domain.Role
		status  string
		current string
		next    string
		want    error
	}{
		"wrong current password": {role: domain.Admin, status: "active", current: "not-it", next: "a-new-password", want: domain.ErrCurrentPasswordIncorrect},
		"missing current":        {role: domain.Admin, status: "active", current: "", next: "a-new-password", want: domain.ErrCurrentPasswordIncorrect},
		"too short":              {role: domain.Admin, status: "active", current: "current-password", next: "short", want: domain.ErrWeakPassword},
		"unchanged":              {role: domain.Admin, status: "active", current: "current-password", next: "current-password", want: domain.ErrPasswordUnchanged},
		"suspended":              {role: domain.Admin, status: "suspended", current: "current-password", next: "a-new-password", want: domain.ErrAccountSuspended},
		"passenger forbidden":    {role: domain.Passenger, status: "active", current: "current-password", next: "a-new-password", want: domain.ErrPasswordChangeForbidden},
		"driver forbidden":       {role: domain.Driver, status: "active", current: "current-password", next: "a-new-password", want: domain.ErrPasswordChangeForbidden},
	}
	for name, testCase := range cases {
		t.Run(name, func(t *testing.T) {
			service, repository, revoker := newPasswordChangeService(t, testCase.role, testCase.status)

			_, _, err := service.ChangePassword(context.Background(), 5, testCase.current, testCase.next)

			if !errors.Is(err, testCase.want) {
				t.Fatalf("ChangePassword() error = %v, want %v", err, testCase.want)
			}
			if repository.updatedHash != "" || len(revoker.subjects) != 0 {
				t.Fatal("a refused change still updated the password or signed sessions out")
			}
		})
	}
}

func TestChangePasswordTreatsAConcurrentChangeAsAWrongPassword(t *testing.T) {
	service, repository, _ := newPasswordChangeService(t, domain.Admin, "active")
	repository.updateErr = domain.ErrPasswordResetStale

	_, _, err := service.ChangePassword(context.Background(), 5, "current-password", "a-new-password")

	if !errors.Is(err, domain.ErrCurrentPasswordIncorrect) {
		t.Fatalf("ChangePassword() error = %v, want ErrCurrentPasswordIncorrect", err)
	}
}
