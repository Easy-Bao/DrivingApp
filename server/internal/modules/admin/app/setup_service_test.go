package app_test

import (
	"context"
	"errors"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubSetupStore struct {
	exists       bool
	createdID    int
	err          error
	createCalls  int
	gotActorID   int
	gotSetup     domain.AdminSetup
	gotHash      string
	gotRequestID string
}

func (stub *stubSetupStore) CreateAdmin(
	ctx context.Context,
	actorID int,
	setup domain.AdminSetup,
	passwordHash string,
	requestID string,
) (int, error) {
	stub.gotActorID = actorID
	return stub.CreateFirstAdmin(ctx, setup, passwordHash, requestID)
}

func (stub *stubSetupStore) AdminAccountExists(context.Context) (bool, error) {
	if stub.err != nil {
		return false, stub.err
	}
	return stub.exists, nil
}

func (stub *stubSetupStore) CreateFirstAdmin(
	_ context.Context,
	setup domain.AdminSetup,
	passwordHash string,
	requestID string,
) (int, error) {
	stub.createCalls++
	stub.gotSetup = setup
	stub.gotHash = passwordHash
	stub.gotRequestID = requestID
	if stub.err != nil {
		return 0, stub.err
	}
	return stub.createdID, nil
}

func TestSetupServiceSetupOpen(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.SetupService
		if _, err := nilService.SetupOpen(t.Context()); err == nil {
			t.Fatal("nil SetupService.SetupOpen() error = nil, want error")
		}
		if _, err := adminapp.NewSetupService(nil, nil).SetupOpen(t.Context()); err == nil {
			t.Fatal("SetupService(nil).SetupOpen() error = nil, want error")
		}
	})

	t.Run("inverts AdminAccountExists and wraps store error", func(t *testing.T) {
		t.Parallel()

		open, err := adminapp.NewSetupService(&stubSetupStore{exists: false}, nil).SetupOpen(t.Context())
		if err != nil || !open {
			t.Fatalf("SetupOpen(exists=false) = (%v, %v), want (true, nil)", open, err)
		}

		open, err = adminapp.NewSetupService(&stubSetupStore{exists: true}, nil).SetupOpen(t.Context())
		if err != nil || open {
			t.Fatalf("SetupOpen(exists=true) = (%v, %v), want (false, nil)", open, err)
		}

		boom := errors.New("db unavailable")
		if _, err := adminapp.NewSetupService(&stubSetupStore{err: boom}, nil).SetupOpen(t.Context()); !errors.Is(err, boom) {
			t.Fatalf("SetupOpen() error = %v, want %v", err, boom)
		}
	})
}

func TestSetupServiceCreateFirstAdmin(t *testing.T) {
	t.Parallel()

	setup := domain.AdminSetup{
		Email:    "admin@example.test",
		Name:     "Primary Admin",
		Phone:    "+639171234567",
		Password: "secret-password",
	}

	t.Run("requires configured store and hasher", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.SetupService
		if _, err := nilService.CreateFirstAdmin(t.Context(), setup, "req-1"); err == nil {
			t.Fatal("nil CreateFirstAdmin() error = nil, want error")
		}
		if _, err := adminapp.NewSetupService(nil, func(string) (string, error) { return "h", nil }).CreateFirstAdmin(t.Context(), setup, "req-1"); err == nil {
			t.Fatal("nil store CreateFirstAdmin() error = nil, want error")
		}
		if _, err := adminapp.NewSetupService(&stubSetupStore{}, nil).CreateFirstAdmin(t.Context(), setup, "req-1"); err == nil {
			t.Fatal("nil hasher CreateFirstAdmin() error = nil, want error")
		}
	})

	t.Run("aborts before store when hashing fails", func(t *testing.T) {
		t.Parallel()

		hashErr := errors.New("hash failure")
		store := &stubSetupStore{createdID: 1}
		service := adminapp.NewSetupService(store, func(string) (string, error) { return "", hashErr })
		if _, err := service.CreateFirstAdmin(t.Context(), setup, "req-2"); !errors.Is(err, hashErr) {
			t.Fatalf("CreateFirstAdmin() error = %v, want %v", err, hashErr)
		}
		if store.createCalls != 0 {
			t.Fatalf("store.CreateFirstAdmin called %d times after hash error, want 0", store.createCalls)
		}
	})

	t.Run("passes password hash and request id to store", func(t *testing.T) {
		t.Parallel()

		store := &stubSetupStore{createdID: 11}
		service := adminapp.NewSetupService(store, func(raw string) (string, error) { return "hashed:" + raw, nil })

		id, err := service.CreateFirstAdmin(t.Context(), setup, "req-99")
		if err != nil {
			t.Fatalf("CreateFirstAdmin() error = %v", err)
		}
		if id != 11 || store.gotHash != "hashed:secret-password" || store.gotRequestID != "req-99" || store.gotSetup != setup {
			t.Fatalf("result=(%d), store=(%q, %q, %+v)", id, store.gotHash, store.gotRequestID, store.gotSetup)
		}

		boom := domain.ErrAdminSetupClosed
		store.err = boom
		if _, err := service.CreateFirstAdmin(t.Context(), setup, "req-100"); !errors.Is(err, boom) {
			t.Fatalf("CreateFirstAdmin() error = %v, want %v", err, boom)
		}
	})
}

func TestSetupServiceAddAdmin(t *testing.T) {
	t.Parallel()

	setup := domain.AdminSetup{
		Email:    "second@example.test",
		Name:     "Second Admin",
		Phone:    "+639171234568",
		Password: "secret-password",
	}
	hash := func(raw string) (string, error) { return "hashed:" + raw, nil }

	t.Run("requires configured store, hasher and acting admin", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.SetupService
		if _, err := nilService.AddAdmin(t.Context(), 1, setup, "req-1"); err == nil {
			t.Fatal("nil AddAdmin() error = nil, want error")
		}
		if _, err := adminapp.NewSetupService(&stubSetupStore{}, nil).AddAdmin(t.Context(), 1, setup, "req-1"); err == nil {
			t.Fatal("nil hasher AddAdmin() error = nil, want error")
		}
		store := &stubSetupStore{createdID: 2}
		if _, err := adminapp.NewSetupService(store, hash).AddAdmin(t.Context(), 0, setup, "req-1"); err == nil {
			t.Fatal("AddAdmin(actor 0) error = nil, want error")
		}
		if store.createCalls != 0 {
			t.Fatalf("store called %d times without an acting admin, want 0", store.createCalls)
		}
	})

	t.Run("passes the acting admin, password hash and request id to store", func(t *testing.T) {
		t.Parallel()

		store := &stubSetupStore{createdID: 12}
		id, err := adminapp.NewSetupService(store, hash).AddAdmin(t.Context(), 9, setup, "req-7")
		if err != nil {
			t.Fatalf("AddAdmin() error = %v", err)
		}
		if id != 12 || store.gotActorID != 9 || store.gotHash != "hashed:secret-password" ||
			store.gotRequestID != "req-7" || store.gotSetup != setup {
			t.Fatalf("result=(%d), store=(%d, %q, %q, %+v)", id, store.gotActorID, store.gotHash, store.gotRequestID, store.gotSetup)
		}

		store.err = domain.ErrAdminSetupEmailTaken
		if _, err := adminapp.NewSetupService(store, hash).AddAdmin(t.Context(), 9, setup, "req-8"); !errors.Is(err, domain.ErrAdminSetupEmailTaken) {
			t.Fatalf("AddAdmin() error = %v, want %v", err, domain.ErrAdminSetupEmailTaken)
		}
	})
}
