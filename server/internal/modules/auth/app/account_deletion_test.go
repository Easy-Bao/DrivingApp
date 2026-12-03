package app_test

import (
	"context"
	"errors"
	"testing"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type accountDeletionStore struct {
	deleted []domain.User
	files   []string
	err     error
}

func (store *accountDeletionStore) DeleteAccount(_ context.Context, expected domain.User) ([]string, error) {
	if store.err != nil {
		return nil, store.err
	}
	store.deleted = append(store.deleted, expected)
	return store.files, nil
}

type fileRemover struct {
	removed     []string
	hadDeadline bool
}

func (remover *fileRemover) Delete(ctx context.Context, key string) error {
	_, remover.hadDeadline = ctx.Deadline()
	remover.removed = append(remover.removed, key)
	return nil
}

func newAccountDeletionService(
	t *testing.T,
	status string,
	store *accountDeletionStore,
) (*authapp.OTPService, *recordingRevoker, *fileRemover) {
	t.Helper()
	hash, err := security.HashPassword("current-password")
	if err != nil {
		t.Fatal(err)
	}
	repository := &otpRepository{account: domain.User{
		ID: 5, Email: "rider@example.test", Role: domain.Passenger, PasswordHash: hash,
		IsVerified: true, AccountStatus: status,
	}}
	revoker := &recordingRevoker{}
	files := &fileRemover{}
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  &otpGateway{},
			Tokens:   otpIssuer{},
			Sessions: newTestRefreshSessionStore(),
		},
		authapp.WithAccessRevoker(revoker),
		authapp.WithAccountDeletion(store, files),
	)
	return service, revoker, files
}

func TestDeleteAccountSignsOutAndRemovesTheProfilePicture(t *testing.T) {
	store := &accountDeletionStore{files: []string{"v1/avatar"}}
	service, revoker, files := newAccountDeletionService(t, "active", store)

	if err := service.DeleteAccount(context.Background(), 5, "current-password"); err != nil {
		t.Fatalf("DeleteAccount() error = %v", err)
	}
	if len(store.deleted) != 1 || store.deleted[0].ID != 5 {
		t.Fatalf("deleted accounts = %v", store.deleted)
	}
	if len(revoker.subjects) != 1 || revoker.subjects[0] != "5" {
		t.Fatalf("revoked subjects = %v, want [5]", revoker.subjects)
	}
	if len(files.removed) != 1 || files.removed[0] != "v1/avatar" || !files.hadDeadline {
		t.Fatalf("removed files = %v (bounded %t)", files.removed, files.hadDeadline)
	}
}

func TestDeleteAccountRefusals(t *testing.T) {
	cases := map[string]struct {
		status   string
		password string
		storeErr error
		want     error
	}{
		"wrong password":     {status: "active", password: "not-it", want: domain.ErrCurrentPasswordIncorrect},
		"missing password":   {status: "active", password: "", want: domain.ErrCurrentPasswordIncorrect},
		"suspended":          {status: "suspended", password: "current-password", want: domain.ErrAccountSuspended},
		"ride in progress":   {status: "active", password: "current-password", storeErr: domain.ErrAccountBusy, want: domain.ErrAccountBusy},
		"wallet not settled": {status: "active", password: "current-password", storeErr: domain.ErrWalletNotSettled, want: domain.ErrWalletNotSettled},
		"changed meanwhile":  {status: "active", password: "current-password", storeErr: domain.ErrPasswordResetStale, want: domain.ErrCurrentPasswordIncorrect},
	}
	for name, testCase := range cases {
		t.Run(name, func(t *testing.T) {
			store := &accountDeletionStore{err: testCase.storeErr, files: []string{"v1/avatar"}}
			service, revoker, files := newAccountDeletionService(t, testCase.status, store)

			err := service.DeleteAccount(context.Background(), 5, testCase.password)

			if !errors.Is(err, testCase.want) {
				t.Fatalf("DeleteAccount() error = %v, want %v", err, testCase.want)
			}
			if len(store.deleted) != 0 || len(revoker.subjects) != 0 || len(files.removed) != 0 {
				t.Fatal("a refused deletion still changed the account")
			}
		})
	}
}
