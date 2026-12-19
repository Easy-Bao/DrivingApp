package app_test

import (
	"context"
	"errors"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubApplicationReader struct {
	items     []domain.DriverApplication
	err       error
	gotDriver *int
	gotLimit  int
	calls     int
}

func (stub *stubApplicationReader) DriverApplications(
	_ context.Context,
	driverID *int,
	limit int,
) ([]domain.DriverApplication, error) {
	stub.calls++
	if driverID != nil {
		id := *driverID
		stub.gotDriver = &id
	}
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.items, nil
}

func TestApplicationServiceList(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil reader fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.ApplicationService
		if _, _, err := nilService.List(t.Context()); err == nil {
			t.Fatal("nil ApplicationService.List() error = nil, want error")
		}
		if _, _, err := adminapp.NewApplicationService(nil).List(t.Context()); err == nil {
			t.Fatal("ApplicationService(nil).List() error = nil, want error")
		}
	})

	t.Run("trims page and sets hasMore when exceeding limit", func(t *testing.T) {
		t.Parallel()

		rows := make([]domain.DriverApplication, adminapp.ApplicationListLimit+1)
		for i := range rows {
			rows[i] = domain.DriverApplication{DriverID: i + 1}
		}
		reader := &stubApplicationReader{items: rows}
		items, more, err := adminapp.NewApplicationService(reader).List(t.Context())
		if err != nil {
			t.Fatalf("List() error = %v", err)
		}
		if reader.gotDriver != nil || reader.gotLimit != adminapp.ApplicationListLimit+1 {
			t.Fatalf("reader args = (%v, %d), want (nil, %d)", reader.gotDriver, reader.gotLimit, adminapp.ApplicationListLimit+1)
		}
		if len(items) != adminapp.ApplicationListLimit || !more {
			t.Fatalf("List() = (%d items, more=%v), want (%d, true)", len(items), more, adminapp.ApplicationListLimit)
		}
	})

	t.Run("sets hasMore false when within limit", func(t *testing.T) {
		t.Parallel()

		reader := &stubApplicationReader{items: []domain.DriverApplication{{DriverID: 1}, {DriverID: 2}}}
		items, more, err := adminapp.NewApplicationService(reader).List(t.Context())
		if err != nil {
			t.Fatalf("List() error = %v", err)
		}
		if len(items) != 2 || more {
			t.Fatalf("List() = (%d items, more=%v), want (2, false)", len(items), more)
		}
	})

	t.Run("wraps reader error", func(t *testing.T) {
		t.Parallel()

		boom := errors.New("query failed")
		if _, _, err := adminapp.NewApplicationService(&stubApplicationReader{err: boom}).List(t.Context()); !errors.Is(err, boom) {
			t.Fatalf("List() error = %v, want %v", err, boom)
		}
	})
}

func TestApplicationServiceGet(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil reader fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.ApplicationService
		if _, err := nilService.Get(t.Context(), 1); err == nil {
			t.Fatal("nil ApplicationService.Get() error = nil, want error")
		}
		if _, err := adminapp.NewApplicationService(nil).Get(t.Context(), 1); err == nil {
			t.Fatal("ApplicationService(nil).Get() error = nil, want error")
		}
	})

	t.Run("non-positive driver id returns ErrApplicationNotFound", func(t *testing.T) {
		t.Parallel()

		reader := &stubApplicationReader{}
		service := adminapp.NewApplicationService(reader)
		for _, id := range []int{0, -4} {
			if _, err := service.Get(t.Context(), id); !errors.Is(err, domain.ErrApplicationNotFound) {
				t.Fatalf("Get(%d) error = %v, want ErrApplicationNotFound", id, err)
			}
		}
		if reader.calls != 0 {
			t.Fatalf("reader called %d times for invalid IDs, want 0", reader.calls)
		}
	})

	t.Run("empty result returns ErrApplicationNotFound", func(t *testing.T) {
		t.Parallel()

		reader := &stubApplicationReader{}
		if _, err := adminapp.NewApplicationService(reader).Get(t.Context(), 12); !errors.Is(err, domain.ErrApplicationNotFound) {
			t.Fatalf("Get(12) error = %v, want ErrApplicationNotFound", err)
		}
	})

	t.Run("returns matched application", func(t *testing.T) {
		t.Parallel()

		want := domain.DriverApplication{DriverID: 12, Name: "Alex Driver"}
		reader := &stubApplicationReader{items: []domain.DriverApplication{want}}
		got, err := adminapp.NewApplicationService(reader).Get(t.Context(), 12)
		if err != nil {
			t.Fatalf("Get(12) error = %v", err)
		}
		if reader.gotDriver == nil || *reader.gotDriver != 12 || reader.gotLimit != 1 {
			t.Fatalf("reader args = (%v, %d), want (12, 1)", reader.gotDriver, reader.gotLimit)
		}
		if got.DriverID != want.DriverID || got.Name != want.Name {
			t.Fatalf("Get(12) = %+v, want %+v", got, want)
		}
	})
}
