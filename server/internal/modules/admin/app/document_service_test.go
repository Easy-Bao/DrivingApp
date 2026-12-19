package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubDocumentReader struct {
	items         []domain.DriverDocument
	err           error
	gotView       domain.DocumentView
	gotExpiringBy time.Time
	gotLimit      int
}

func (stub *stubDocumentReader) DriverDocuments(
	_ context.Context,
	view domain.DocumentView,
	expiringBy time.Time,
	limit int,
) ([]domain.DriverDocument, error) {
	stub.gotView = view
	stub.gotExpiringBy = expiringBy
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.items, nil
}

func TestDocumentServiceList(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil reader fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.DocumentService
		if _, _, err := nilService.List(t.Context(), domain.DocumentsPending); err == nil {
			t.Fatal("nil DocumentService.List() error = nil, want error")
		}
		if _, _, err := adminapp.NewDocumentService(nil).List(t.Context(), domain.DocumentsPending); err == nil {
			t.Fatal("DocumentService(nil).List() error = nil, want error")
		}
	})

	t.Run("computes UTC expiry cutoff and trims extra row", func(t *testing.T) {
		t.Parallel()

		manila := time.FixedZone("Asia/Manila", 8*60*60)
		now := time.Date(2026, 6, 10, 15, 30, 0, 0, manila)
		rows := make([]domain.DriverDocument, adminapp.DocumentListLimit+1)
		for i := range rows {
			rows[i] = domain.DriverDocument{ID: i + 1}
		}
		reader := &stubDocumentReader{items: rows}
		service := adminapp.NewDocumentService(reader).WithClock(func() time.Time { return now })

		items, more, err := service.List(t.Context(), domain.DocumentsExpiring)
		if err != nil {
			t.Fatalf("List() error = %v", err)
		}
		wantCutoff := now.UTC().AddDate(0, 0, adminapp.ExpiringDocumentDays)
		if reader.gotView != domain.DocumentsExpiring || !reader.gotExpiringBy.Equal(wantCutoff) || reader.gotExpiringBy.Location() != time.UTC {
			t.Fatalf("reader args = (%q, %v), want (%q, %v UTC)", reader.gotView, reader.gotExpiringBy, domain.DocumentsExpiring, wantCutoff)
		}
		if reader.gotLimit != adminapp.DocumentListLimit+1 {
			t.Fatalf("reader limit = %d, want %d", reader.gotLimit, adminapp.DocumentListLimit+1)
		}
		if len(items) != adminapp.DocumentListLimit || !more {
			t.Fatalf("List() = (%d items, more=%v), want (%d, true)", len(items), more, adminapp.DocumentListLimit)
		}
	})

	t.Run("wraps reader error", func(t *testing.T) {
		t.Parallel()

		boom := errors.New("read failed")
		service := adminapp.NewDocumentService(&stubDocumentReader{err: boom})
		if _, _, err := service.List(t.Context(), domain.DocumentsRejected); !errors.Is(err, boom) {
			t.Fatalf("List() error = %v, want %v", err, boom)
		}
	})
}
