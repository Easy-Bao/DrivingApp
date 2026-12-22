package app

import (
	"context"
	"errors"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
)

type fakeStore struct {
	balance   int64
	entries   []domain.Entry
	gotBefore int64
	gotLimit  int
	err       error
}

func (store *fakeStore) Balance(context.Context, int) (int64, error) {
	return store.balance, store.err
}

func (store *fakeStore) HistorySnapshot(ctx context.Context, driverID int, limit int) (int64, []domain.Entry, error) {
	entries, err := store.Entries(ctx, driverID, 0, limit)
	return store.balance, entries, err
}

func (store *fakeStore) Entries(_ context.Context, _ int, beforeID int64, limit int) ([]domain.Entry, error) {
	store.gotBefore, store.gotLimit = beforeID, limit
	if len(store.entries) > limit {
		return store.entries[:limit], store.err
	}
	return store.entries, store.err
}

func TestSummaryReportsBookingAvailability(t *testing.T) {
	t.Parallel()

	summary, err := NewService(&fakeStore{balance: 3}).Summary(context.Background(), 7)
	if err != nil {
		t.Fatal(err)
	}
	if summary.Balance != 3 || summary.CanTakeBookings || summary.BookingFee != domain.BookingFee {
		t.Fatalf("summary = %+v", summary)
	}
}

func TestEntriesPagesWithLookahead(t *testing.T) {
	t.Parallel()

	store := &fakeStore{entries: []domain.Entry{{ID: 9}, {ID: 8}, {ID: 7}}}
	page, err := NewService(store).Entries(context.Background(), 7, 10, 2)
	if err != nil {
		t.Fatal(err)
	}
	if store.gotBefore != 10 || store.gotLimit != 3 {
		t.Fatalf("store called with before %d limit %d", store.gotBefore, store.gotLimit)
	}
	if len(page.Entries) != 2 || page.NextBeforeID != 8 {
		t.Fatalf("page = %+v", page)
	}
}

func TestEntriesClampsLimitAndHasNoNextPageAtTheEnd(t *testing.T) {
	t.Parallel()

	store := &fakeStore{entries: []domain.Entry{{ID: 1}}}
	page, err := NewService(store).Entries(context.Background(), 7, -4, 500)
	if err != nil {
		t.Fatal(err)
	}
	if store.gotBefore != 0 || store.gotLimit != MaxEntryPageSize+1 {
		t.Fatalf("store called with before %d limit %d", store.gotBefore, store.gotLimit)
	}
	if page.NextBeforeID != 0 || len(page.Entries) != 1 {
		t.Fatalf("page = %+v", page)
	}
}

func TestServiceWithoutStoreIsUnavailable(t *testing.T) {
	t.Parallel()

	if _, err := NewService(nil).Summary(context.Background(), 7); !errors.Is(err, ErrServiceUnavailable) {
		t.Fatalf("Summary error = %v", err)
	}
}
