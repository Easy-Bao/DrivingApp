package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubPaymentStore struct {
	settlements []domain.Settlement
	ledger      []domain.WalletLedgerEntry
	earnings    []domain.DriverEarnings
	err         error

	gotView           domain.SettlementView
	gotSettlementID   int
	gotAdminID        int
	gotResolution     string
	gotNote           string
	gotAt             time.Time
	gotLimit          int
	resolveCallCount  int
	settlementCalls   int
	walletLedgerCalls int
}

func (stub *stubPaymentStore) Settlements(
	_ context.Context,
	view domain.SettlementView,
	settlementID int,
	_ domain.ListQuery,
	limit int,
) ([]domain.Settlement, error) {
	stub.settlementCalls++
	stub.gotView = view
	stub.gotSettlementID = settlementID
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.settlements, nil
}

func (stub *stubPaymentStore) ResolveSettlement(
	_ context.Context,
	settlementID int,
	adminID int,
	resolution string,
	note string,
	at time.Time,
) error {
	stub.resolveCallCount++
	stub.gotSettlementID = settlementID
	stub.gotAdminID = adminID
	stub.gotResolution = resolution
	stub.gotNote = note
	stub.gotAt = at
	return stub.err
}

func (stub *stubPaymentStore) WalletLedger(_ context.Context, _ domain.ListQuery, limit int) ([]domain.WalletLedgerEntry, error) {
	stub.walletLedgerCalls++
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.ledger, nil
}

func (stub *stubPaymentStore) DriverEarnings(_ context.Context, _ domain.ListQuery, limit int) ([]domain.DriverEarnings, error) {
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.earnings, nil
}

func TestPaymentServiceNilGuards(t *testing.T) {
	t.Parallel()

	services := []*adminapp.PaymentService{nil, adminapp.NewPaymentService(nil)}
	for i, service := range services {
		if _, err := service.Settlements(t.Context(), domain.SettlementViewAll, domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: Settlements() error = nil, want error", i)
		}
		if _, err := service.Settlement(t.Context(), 1); err == nil {
			t.Fatalf("case %d: Settlement() error = nil, want error", i)
		}
		if err := service.ResolveSettlement(t.Context(), 1, 2, "reconciled", "ok"); err == nil {
			t.Fatalf("case %d: ResolveSettlement() error = nil, want error", i)
		}
		if _, err := service.WalletLedger(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: WalletLedger() error = nil, want error", i)
		}
		if _, err := service.DriverEarnings(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: DriverEarnings() error = nil, want error", i)
		}
	}
}

func TestPaymentServiceSettlementsAndLookup(t *testing.T) {
	t.Parallel()

	t.Run("paginates settlements with cursor", func(t *testing.T) {
		t.Parallel()

		base := time.Date(2026, 8, 2, 9, 0, 0, 0, time.UTC)
		rows := make([]domain.Settlement, adminapp.PaymentListLimit+1)
		for i := range rows {
			rows[i] = domain.Settlement{ID: 500 - i, CreatedAt: base.Add(-time.Duration(i) * time.Minute)}
		}
		store := &stubPaymentStore{settlements: rows}
		page, err := adminapp.NewPaymentService(store).Settlements(t.Context(), domain.SettlementViewAttention, domain.ListQuery{})
		if err != nil {
			t.Fatalf("Settlements() error = %v", err)
		}
		if store.gotView != domain.SettlementViewAttention || store.gotSettlementID != 0 || store.gotLimit != adminapp.PaymentListLimit+1 {
			t.Fatalf("store args = (%q, %d, %d)", store.gotView, store.gotSettlementID, store.gotLimit)
		}
		if len(page.Items) != adminapp.PaymentListLimit || !page.HasMore() {
			t.Fatalf("page = (%d items, next=%q)", len(page.Items), page.NextCursor)
		}
	})

	t.Run("single settlement validates id and handles empty result", func(t *testing.T) {
		t.Parallel()

		store := &stubPaymentStore{}
		service := adminapp.NewPaymentService(store)
		if _, err := service.Settlement(t.Context(), 0); !errors.Is(err, domain.ErrSettlementNotFound) {
			t.Fatalf("Settlement(0) error = %v, want ErrSettlementNotFound", err)
		}
		if store.settlementCalls != 0 {
			t.Fatalf("store.Settlements called %d times for id=0, want 0", store.settlementCalls)
		}
		if _, err := service.Settlement(t.Context(), 44); !errors.Is(err, domain.ErrSettlementNotFound) {
			t.Fatalf("Settlement(44) empty error = %v, want ErrSettlementNotFound", err)
		}
		store.settlements = []domain.Settlement{{ID: 44, GrossFare: 25000}}
		got, err := service.Settlement(t.Context(), 44)
		if err != nil || got.ID != 44 {
			t.Fatalf("Settlement(44) = (%+v, %v), want ID 44", got, err)
		}
		if store.gotView != domain.SettlementViewAll || store.gotLimit != 1 {
			t.Fatalf("store args = (%q, %d), want (%q, 1)", store.gotView, store.gotLimit, domain.SettlementViewAll)
		}
	})
}

func TestPaymentServiceResolveSettlement(t *testing.T) {
	t.Parallel()

	t.Run("rejects invalid id, outcome, or note", func(t *testing.T) {
		t.Parallel()

		cases := []struct {
			name       string
			id         int
			resolution string
			note       string
			want       error
		}{
			{name: "zero id", id: 0, resolution: "reconciled", note: "ok", want: domain.ErrSettlementNotFound},
			{name: "invalid resolution", id: 5, resolution: "refunded", note: "ok", want: domain.ErrInvalidSettlementOutcome},
			{name: "blank note", id: 5, resolution: "waived", note: "   ", want: domain.ErrReviewNoteRequired},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				t.Parallel()

				store := &stubPaymentStore{}
				err := adminapp.NewPaymentService(store).ResolveSettlement(t.Context(), tc.id, 1, tc.resolution, tc.note)
				if !errors.Is(err, tc.want) {
					t.Fatalf("ResolveSettlement() error = %v, want %v", err, tc.want)
				}
				if store.resolveCallCount != 0 {
					t.Fatalf("store.ResolveSettlement called %d times, want 0", store.resolveCallCount)
				}
			})
		}
	})

	t.Run("normalizes decision and records UTC clock", func(t *testing.T) {
		t.Parallel()

		manila := time.FixedZone("Asia/Manila", 8*60*60)
		now := time.Date(2026, 8, 5, 18, 0, 0, 0, manila)
		store := &stubPaymentStore{}
		service := adminapp.NewPaymentService(store).WithClock(func() time.Time { return now })

		if err := service.ResolveSettlement(t.Context(), 17, 3, " Reconciled ", "  matched receipt  "); err != nil {
			t.Fatalf("ResolveSettlement() error = %v", err)
		}
		if store.gotSettlementID != 17 || store.gotAdminID != 3 || store.gotResolution != "reconciled" || store.gotNote != "matched receipt" {
			t.Fatalf("store received (%d, %d, %q, %q)", store.gotSettlementID, store.gotAdminID, store.gotResolution, store.gotNote)
		}
		if !store.gotAt.Equal(now.UTC()) || store.gotAt.Location() != time.UTC {
			t.Fatalf("store timestamp = %v, want %v UTC", store.gotAt, now.UTC())
		}
	})
}

func TestPaymentServiceLedgerAndEarnings(t *testing.T) {
	t.Parallel()

	base := time.Date(2026, 8, 5, 10, 0, 0, 0, time.UTC)
	ledger := make([]domain.WalletLedgerEntry, adminapp.PaymentListLimit+1)
	earnings := make([]domain.DriverEarnings, adminapp.PaymentListLimit+1)
	for i := range ledger {
		ledger[i] = domain.WalletLedgerEntry{ID: i + 1, CreatedAt: base.Add(-time.Duration(i) * time.Second)}
		earnings[i] = domain.DriverEarnings{DriverID: i + 1}
	}
	store := &stubPaymentStore{ledger: ledger, earnings: earnings}
	service := adminapp.NewPaymentService(store)

	page, err := service.WalletLedger(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("WalletLedger() error = %v", err)
	}
	if len(page.Items) != adminapp.PaymentListLimit || !page.HasMore() {
		t.Fatalf("WalletLedger() = (%d items, next=%q)", len(page.Items), page.NextCursor)
	}

	earningsPage, err := service.DriverEarnings(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("DriverEarnings() error = %v", err)
	}
	if len(earningsPage.Items) != adminapp.PaymentListLimit || !earningsPage.HasMore() {
		t.Fatalf("DriverEarnings() = (%d items, next=%q)", len(earningsPage.Items), earningsPage.NextCursor)
	}
}
