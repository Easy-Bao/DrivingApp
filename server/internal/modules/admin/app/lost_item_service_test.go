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

func (stub *stubLostItemStore) LostItemReports(_ context.Context, _ domain.ListQuery, limit int) ([]domain.LostItemReport, error) {
	stub.gotLimit = limit
	return stub.reports, stub.err
}

func TestLostItemService(t *testing.T) {
	t.Parallel()

	if _, err := adminapp.NewLostItemService(nil).LostItemReports(t.Context(), domain.ListQuery{}); err == nil {
		t.Fatal("nil store LostItemReports() error = nil, want error")
	}

	store := &stubLostItemStore{reports: make([]domain.LostItemReport, adminapp.LostItemListLimit+1)}
	page, err := adminapp.NewLostItemService(store).LostItemReports(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("LostItemReports() error = %v", err)
	}
	if store.gotLimit != adminapp.LostItemListLimit+1 || len(page.Items) != adminapp.LostItemListLimit || !page.HasMore() {
		t.Fatalf("limit = %d, got %d reports, more = %v", store.gotLimit, len(page.Items), page.HasMore())
	}

	store.reports = store.reports[:3]
	if page, _ := adminapp.NewLostItemService(store).LostItemReports(t.Context(), domain.ListQuery{}); len(page.Items) != 3 || page.HasMore() {
		t.Fatalf("got %d reports, more = %v; want 3 and no more", len(page.Items), page.HasMore())
	}

	store.err = errors.New("database down")
	if _, err := adminapp.NewLostItemService(store).LostItemReports(t.Context(), domain.ListQuery{}); !errors.Is(err, store.err) {
		t.Fatalf("error = %v, want it wrapped", err)
	}
}
