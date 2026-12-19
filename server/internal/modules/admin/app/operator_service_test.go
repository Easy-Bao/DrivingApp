package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubOperatorStore struct {
	operators []domain.Operator
	events    []domain.AuditEvent
	err       error
	gotLimit  int
	gotView   domain.AuditView
	gotQuery  domain.ListQuery
	recorded  []domain.AuditRecord
}

func (stub *stubOperatorStore) Operators(_ context.Context, limit int) ([]domain.Operator, error) {
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.operators, nil
}

func (stub *stubOperatorStore) AuditEvents(
	_ context.Context,
	view domain.AuditView,
	query domain.ListQuery,
	limit int,
) ([]domain.AuditEvent, error) {
	stub.gotView = view
	stub.gotQuery = query
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.events, nil
}

func (stub *stubOperatorStore) RecordAuditEvent(_ context.Context, record domain.AuditRecord) error {
	if stub.err != nil {
		return stub.err
	}
	stub.recorded = append(stub.recorded, record)
	return nil
}

func TestOperatorServiceOperators(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.OperatorService
		if _, _, err := nilService.Operators(t.Context()); err == nil {
			t.Fatal("nil OperatorService.Operators() error = nil, want error")
		}
		if _, _, err := adminapp.NewOperatorService(nil).Operators(t.Context()); err == nil {
			t.Fatal("OperatorService(nil).Operators() error = nil, want error")
		}
	})

	t.Run("trims page when extra operator returned", func(t *testing.T) {
		t.Parallel()

		rows := make([]domain.Operator, adminapp.OperatorListLimit+1)
		for i := range rows {
			rows[i] = domain.Operator{ID: i + 1}
		}
		store := &stubOperatorStore{operators: rows}
		items, more, err := adminapp.NewOperatorService(store).Operators(t.Context())
		if err != nil {
			t.Fatalf("Operators() error = %v", err)
		}
		if store.gotLimit != adminapp.OperatorListLimit+1 || len(items) != adminapp.OperatorListLimit || !more {
			t.Fatalf("Operators() = (%d, more=%v, limit=%d), want (%d, true, %d)", len(items), more, store.gotLimit, adminapp.OperatorListLimit, adminapp.OperatorListLimit+1)
		}
	})
}

func TestOperatorServiceAuditEvents(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.OperatorService
		if _, err := nilService.AuditEvents(t.Context(), domain.AuditViewAdmins, domain.ListQuery{}); err == nil {
			t.Fatal("nil OperatorService.AuditEvents() error = nil, want error")
		}
		if _, err := adminapp.NewOperatorService(nil).AuditEvents(t.Context(), domain.AuditViewAdmins, domain.ListQuery{}); err == nil {
			t.Fatal("OperatorService(nil).AuditEvents() error = nil, want error")
		}
	})

	t.Run("builds cursor from last visible event", func(t *testing.T) {
		t.Parallel()

		base := time.Date(2026, 7, 1, 12, 0, 0, 0, time.UTC)
		rows := make([]domain.AuditEvent, adminapp.AuditListLimit+1)
		for i := range rows {
			rows[i] = domain.AuditEvent{ID: 1000 - i, CreatedAt: base.Add(-time.Duration(i) * time.Second)}
		}
		store := &stubOperatorStore{events: rows}
		query := domain.ListQuery{Search: "suspend"}

		page, err := adminapp.NewOperatorService(store).AuditEvents(t.Context(), domain.AuditViewAll, query)
		if err != nil {
			t.Fatalf("AuditEvents() error = %v", err)
		}
		if store.gotView != domain.AuditViewAll || store.gotQuery.Search != "suspend" || store.gotLimit != adminapp.AuditListLimit+1 {
			t.Fatalf("store args = (%q, %+v, %d)", store.gotView, store.gotQuery, store.gotLimit)
		}
		if len(page.Items) != adminapp.AuditListLimit || !page.HasMore() {
			t.Fatalf("page = (%d items, next=%q), want (%d, non-empty)", len(page.Items), page.NextCursor, adminapp.AuditListLimit)
		}
		last := page.Items[len(page.Items)-1]
		wantCursor := (domain.ListCursor{At: last.CreatedAt, ID: int64(last.ID)}).String()
		if page.NextCursor != wantCursor {
			t.Fatalf("NextCursor = %q, want %q", page.NextCursor, wantCursor)
		}
	})
}

func TestOperatorServiceRecord(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		valid := domain.AuditRecord{ActorID: 1, Action: "user.suspend", TargetType: "driver", RequestID: "req-1"}
		var nilService *adminapp.OperatorService
		if err := nilService.Record(t.Context(), valid); err == nil {
			t.Fatal("nil OperatorService.Record() error = nil, want error")
		}
		if err := adminapp.NewOperatorService(nil).Record(t.Context(), valid); err == nil {
			t.Fatal("OperatorService(nil).Record() error = nil, want error")
		}
	})

	t.Run("rejects incomplete entries", func(t *testing.T) {
		t.Parallel()

		cases := []struct {
			name   string
			record domain.AuditRecord
		}{
			{name: "missing actor id", record: domain.AuditRecord{Action: "a", TargetType: "t", RequestID: "r"}},
			{name: "negative actor id", record: domain.AuditRecord{ActorID: -2, Action: "a", TargetType: "t", RequestID: "r"}},
			{name: "missing action", record: domain.AuditRecord{ActorID: 1, TargetType: "t", RequestID: "r"}},
			{name: "missing target type", record: domain.AuditRecord{ActorID: 1, Action: "a", RequestID: "r"}},
			{name: "missing request id", record: domain.AuditRecord{ActorID: 1, Action: "a", TargetType: "t"}},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				t.Parallel()

				store := &stubOperatorStore{}
				if err := adminapp.NewOperatorService(store).Record(t.Context(), tc.record); err == nil {
					t.Fatalf("Record(%+v) error = nil, want error", tc.record)
				}
				if len(store.recorded) != 0 {
					t.Fatalf("store.RecordAuditEvent called %d times, want 0", len(store.recorded))
				}
			})
		}
	})

	t.Run("persists complete audit entry and wraps store errors", func(t *testing.T) {
		t.Parallel()

		record := domain.AuditRecord{ActorID: 4, Action: "pricing.update", TargetType: "pricing", TargetID: "1", RequestID: "req-9"}
		store := &stubOperatorStore{}
		if err := adminapp.NewOperatorService(store).Record(t.Context(), record); err != nil {
			t.Fatalf("Record() error = %v", err)
		}
		if len(store.recorded) != 1 || store.recorded[0] != record {
			t.Fatalf("recorded = %+v, want [%+v]", store.recorded, record)
		}

		boom := errors.New("insert failed")
		if err := adminapp.NewOperatorService(&stubOperatorStore{err: boom}).Record(t.Context(), record); !errors.Is(err, boom) {
			t.Fatalf("Record() error = %v, want %v", err, boom)
		}
	})
}
