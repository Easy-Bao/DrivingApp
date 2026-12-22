package app_test

import (
	"context"
	"errors"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubLostItemStore struct {
	reports  []domain.LostItemReport
	err      error
	gotLimit int
}

func (stub *stubLostItemStore) LostItemReports(_ context.Context, limit int) ([]domain.LostItemReport, error) {
	stub.gotLimit = limit
	return stub.reports, stub.err
}

func TestLostItemService(t *testing.T) {
	t.Parallel()

	if _, _, err := adminapp.NewLostItemService(nil).LostItemReports(t.Context()); err == nil {
		t.Fatal("nil store LostItemReports() error = nil, want error")
	}

	store := &stubLostItemStore{reports: make([]domain.LostItemReport, adminapp.LostItemListLimit+1)}
	reports, more, err := adminapp.NewLostItemService(store).LostItemReports(t.Context())
	if err != nil {
		t.Fatalf("LostItemReports() error = %v", err)
	}
	if store.gotLimit != adminapp.LostItemListLimit+1 || len(reports) != adminapp.LostItemListLimit || !more {
		t.Fatalf("limit = %d, got %d reports, more = %v", store.gotLimit, len(reports), more)
	}

	store.reports = store.reports[:3]
	if reports, more, _ := adminapp.NewLostItemService(store).LostItemReports(t.Context()); len(reports) != 3 || more {
		t.Fatalf("got %d reports, more = %v; want 3 and no more", len(reports), more)
	}

	store.err = errors.New("database down")
	if _, _, err := adminapp.NewLostItemService(store).LostItemReports(t.Context()); !errors.Is(err, store.err) {
		t.Fatalf("error = %v, want it wrapped", err)
	}
}
