package app_test

import (
	"context"
	"errors"
	"strings"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubAccountStore struct {
	account        domain.Account
	accountErr     error
	updateErr      error
	accountCalls   []int
	updatedID      int
	updatedRawName string
}

func (stub *stubAccountStore) Account(_ context.Context, id int) (domain.Account, error) {
	stub.accountCalls = append(stub.accountCalls, id)
	if stub.accountErr != nil {
		return domain.Account{}, stub.accountErr
	}
	return stub.account, nil
}

func (stub *stubAccountStore) UpdateAccountName(_ context.Context, id int, name string) error {
	stub.updatedID = id
	stub.updatedRawName = name
	if stub.updateErr != nil {
		return stub.updateErr
	}
	stub.account.Name = name
	return nil
}

func TestAccountServiceCurrent(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.AccountService
		if _, err := nilService.Current(t.Context(), 1); err == nil {
			t.Fatal("nil AccountService.Current() error = nil, want error")
		}
		if _, err := adminapp.NewAccountService(nil).Current(t.Context(), 1); err == nil {
			t.Fatal("AccountService(nil).Current() error = nil, want error")
		}
	})

	t.Run("non-positive id returns ErrAccountNotFound", func(t *testing.T) {
		t.Parallel()

		store := &stubAccountStore{}
		service := adminapp.NewAccountService(store)
		for _, id := range []int{0, -3} {
			if _, err := service.Current(t.Context(), id); !errors.Is(err, domain.ErrAccountNotFound) {
				t.Fatalf("Current(%d) error = %v, want ErrAccountNotFound", id, err)
			}
		}
		if len(store.accountCalls) != 0 {
			t.Fatalf("store.Account called %d times for invalid IDs, want 0", len(store.accountCalls))
		}
	})

	t.Run("wraps store error", func(t *testing.T) {
		t.Parallel()

		boom := errors.New("db offline")
		service := adminapp.NewAccountService(&stubAccountStore{accountErr: boom})
		if _, err := service.Current(t.Context(), 7); !errors.Is(err, boom) {
			t.Fatalf("Current() error = %v, want %v", err, boom)
		}
	})

	t.Run("returns stored account", func(t *testing.T) {
		t.Parallel()

		want := domain.Account{ID: 7, Name: "Ops Lead", Email: "ops@example.test"}
		store := &stubAccountStore{account: want}
		got, err := adminapp.NewAccountService(store).Current(t.Context(), 7)
		if err != nil {
			t.Fatalf("Current() error = %v", err)
		}
		if got != want {
			t.Fatalf("Current() = %+v, want %+v", got, want)
		}
	})
}

func TestAccountServiceRename(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.AccountService
		if _, err := nilService.Rename(t.Context(), 1, "Ada"); err == nil {
			t.Fatal("nil AccountService.Rename() error = nil, want error")
		}
		if _, err := adminapp.NewAccountService(nil).Rename(t.Context(), 1, "Ada"); err == nil {
			t.Fatal("AccountService(nil).Rename() error = nil, want error")
		}
	})

	t.Run("rejects invalid inputs before touching store", func(t *testing.T) {
		t.Parallel()

		cases := []struct {
			name string
			id   int
			raw  string
			want error
		}{
			{name: "zero id", id: 0, raw: "Ada", want: domain.ErrAccountNotFound},
			{name: "negative id", id: -1, raw: "Ada", want: domain.ErrAccountNotFound},
			{name: "blank name", id: 5, raw: "   \t  ", want: domain.ErrAccountNameEmpty},
			{name: "overlong name", id: 5, raw: strings.Repeat("a", domain.MaxAccountNameLength+1), want: domain.ErrAccountNameLong},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				t.Parallel()

				store := &stubAccountStore{}
				_, err := adminapp.NewAccountService(store).Rename(t.Context(), tc.id, tc.raw)
				if !errors.Is(err, tc.want) {
					t.Fatalf("Rename(%d, %q) error = %v, want %v", tc.id, tc.raw, err, tc.want)
				}
				if store.updatedID != 0 {
					t.Fatalf("UpdateAccountName called with id %d, want no call", store.updatedID)
				}
			})
		}
	})

	t.Run("normalizes whitespace and reloads account", func(t *testing.T) {
		t.Parallel()

		store := &stubAccountStore{account: domain.Account{ID: 9, Name: "Old"}}
		got, err := adminapp.NewAccountService(store).Rename(t.Context(), 9, "  Ada   Lovelace \n")
		if err != nil {
			t.Fatalf("Rename() error = %v", err)
		}
		if store.updatedID != 9 || store.updatedRawName != "Ada Lovelace" {
			t.Fatalf("UpdateAccountName = (%d, %q), want (9, %q)", store.updatedID, store.updatedRawName, "Ada Lovelace")
		}
		if got.Name != "Ada Lovelace" {
			t.Fatalf("returned account name = %q, want %q", got.Name, "Ada Lovelace")
		}
	})

	t.Run("wraps update error", func(t *testing.T) {
		t.Parallel()

		boom := errors.New("write conflict")
		store := &stubAccountStore{updateErr: boom}
		if _, err := adminapp.NewAccountService(store).Rename(t.Context(), 9, "Ada"); !errors.Is(err, boom) {
			t.Fatalf("Rename() error = %v, want %v", err, boom)
		}
	})
}
