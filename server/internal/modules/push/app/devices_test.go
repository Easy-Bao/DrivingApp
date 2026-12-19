package app

import (
	"context"
	"errors"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

type deviceStoreStub struct {
	saved   []domain.Device
	keep    int
	removed []string
	err     error
}

func (stub *deviceStoreStub) SaveDevice(_ context.Context, device domain.Device, keep int) error {
	stub.saved = append(stub.saved, device)
	stub.keep = keep
	return stub.err
}

func (stub *deviceStoreStub) RemoveDevice(_ context.Context, _ int, token string) error {
	stub.removed = append(stub.removed, token)
	return stub.err
}

func TestRegisterSavesNormalizedDeviceWithLimit(t *testing.T) {
	store := &deviceStoreStub{}
	if err := NewDeviceService(store).Register(context.Background(), 4, " token ", "ANDROID"); err != nil {
		t.Fatalf("Register() error = %v", err)
	}
	if len(store.saved) != 1 || store.saved[0].Token != "token" || store.keep != domain.MaxDevicesPerUser {
		t.Fatalf("saved = %+v keep = %d", store.saved, store.keep)
	}
}

func TestRegisterRejectsInvalidDeviceBeforeSaving(t *testing.T) {
	store := &deviceStoreStub{}
	err := NewDeviceService(store).Register(context.Background(), 4, "token", "web")
	if !errors.Is(err, domain.ErrInvalidDevice) || len(store.saved) != 0 {
		t.Fatalf("Register() error = %v saved = %d", err, len(store.saved))
	}
}

func TestUnregisterRemovesNormalizedToken(t *testing.T) {
	store := &deviceStoreStub{}
	if err := NewDeviceService(store).Unregister(context.Background(), 4, " token "); err != nil {
		t.Fatalf("Unregister() error = %v", err)
	}
	if len(store.removed) != 1 || store.removed[0] != "token" {
		t.Fatalf("removed = %v", store.removed)
	}
}

func TestServiceWithoutStoreIsUnavailable(t *testing.T) {
	if err := NewDeviceService(nil).Register(context.Background(), 1, "token", "android"); !errors.Is(err, ErrPersistenceUnavailable) {
		t.Fatalf("Register() error = %v", err)
	}
}
