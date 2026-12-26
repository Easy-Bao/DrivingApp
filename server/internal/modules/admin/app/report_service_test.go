package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubReportStore struct {
	err          error
	gotWindow    domain.ReportWindow
	gotLimit     int
	gotUntil     time.Time
	calledMethod string
}

func (stub *stubReportStore) TripsByDay(_ context.Context, window domain.ReportWindow) ([]domain.TripDayRow, error) {
	stub.calledMethod = "trips"
	stub.gotWindow = window
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.TripDayRow{{Requested: 5}}, nil
}

func (stub *stubReportStore) RevenueByDay(_ context.Context, window domain.ReportWindow) ([]domain.RevenueDayRow, error) {
	stub.calledMethod = "revenue"
	stub.gotWindow = window
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.RevenueDayRow{{PaidAmount: 8_400}}, nil
}

func (stub *stubReportStore) DriverPerformance(_ context.Context, window domain.ReportWindow, limit int) ([]domain.DriverPerformanceRow, error) {
	stub.calledMethod = "drivers"
	stub.gotWindow = window
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.DriverPerformanceRow{{DriverID: 7}}, nil
}

func (stub *stubReportStore) RiderCohorts(_ context.Context, window domain.ReportWindow) ([]domain.RiderCohortRow, error) {
	stub.calledMethod = "riders"
	stub.gotWindow = window
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.RiderCohortRow{{Riders: 12}}, nil
}

func (stub *stubReportStore) Cancellations(_ context.Context, window domain.ReportWindow) ([]domain.CancellationRow, error) {
	stub.calledMethod = "cancellations"
	stub.gotWindow = window
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.CancellationRow{{Cancellations: 3}}, nil
}

func (stub *stubReportStore) PeakHours(_ context.Context, window domain.ReportWindow) ([]domain.PeakHourRow, error) {
	stub.calledMethod = "peak-hours"
	stub.gotWindow = window
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.PeakHourRow{{Hour: 8, Requested: 9}}, nil
}

func (stub *stubReportStore) DocumentExpiry(_ context.Context, until time.Time) ([]domain.DocumentExpiryRow, error) {
	stub.calledMethod = "document-expiry"
	stub.gotUntil = until
	if stub.err != nil {
		return nil, stub.err
	}
	return []domain.DocumentExpiryRow{{Documents: 4}}, nil
}

func TestReportServiceReport(t *testing.T) {
	t.Parallel()

	t.Run("nil receiver and nil store fail closed", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.ReportService
		if _, err := nilService.Report(t.Context(), domain.ReportTrips, domain.ReportRangeToday); err == nil {
			t.Fatal("nil ReportService.Report() error = nil, want error")
		}
		if _, err := adminapp.NewReportService(nil, nil).Report(t.Context(), domain.ReportTrips, domain.ReportRangeToday); err == nil {
			t.Fatal("ReportService(nil).Report() error = nil, want error")
		}
	})

	t.Run("dispatches every known report kind with reporting window", func(t *testing.T) {
		t.Parallel()

		manila := time.FixedZone("Asia/Manila", 8*60*60)
		now := time.Date(2026, 9, 15, 14, 0, 0, 0, manila)
		wantStart, wantEnd := domain.ReportRangeLast7Days.Bounds(now, manila)
		wantUntil := time.Date(2026, time.September+adminapp.DocumentExpiryMonthsAhead, 1, 0, 0, 0, 0, manila)

		kinds := []domain.ReportKind{
			domain.ReportTrips,
			domain.ReportRevenue,
			domain.ReportDrivers,
			domain.ReportRiders,
			domain.ReportCancellations,
			domain.ReportPeakHours,
			domain.ReportDocumentExpiry,
		}
		for _, kind := range kinds {
			t.Run(string(kind), func(t *testing.T) {
				t.Parallel()

				store := &stubReportStore{}
				service := adminapp.NewReportService(store, manila).WithClock(func() time.Time { return now })
				report, err := service.Report(t.Context(), kind, domain.ReportRangeLast7Days)
				if err != nil {
					t.Fatalf("Report(%q) error = %v", kind, err)
				}
				if store.calledMethod != string(kind) {
					t.Fatalf("called store method = %q, want %q", store.calledMethod, kind)
				}
				if report.Kind != kind || !report.Window.Start.Equal(wantStart) || !report.Window.End.Equal(wantEnd) || report.Window.Timezone != manila.String() {
					t.Fatalf("window = %+v, want [%v, %v) tz=%q", report.Window, wantStart, wantEnd, manila.String())
				}
				if kind == domain.ReportDrivers && store.gotLimit != adminapp.ReportDriverLimit {
					t.Fatalf("driver performance limit = %d, want %d", store.gotLimit, adminapp.ReportDriverLimit)
				}
				if kind == domain.ReportDocumentExpiry && !store.gotUntil.Equal(wantUntil) {
					t.Fatalf("document expiry until = %v, want %v", store.gotUntil, wantUntil)
				}
			})
		}
	})

	t.Run("defaults nil location to UTC, rejects unknown kind, and wraps store errors", func(t *testing.T) {
		t.Parallel()

		store := &stubReportStore{}
		service := adminapp.NewReportService(store, nil)
		report, err := service.Report(t.Context(), domain.ReportTrips, domain.ReportRangeToday)
		if err != nil || report.Window.Timezone != time.UTC.String() {
			t.Fatalf("Report(nil tz) = (%+v, %v), want UTC timezone", report.Window, err)
		}

		if _, err := service.Report(t.Context(), domain.ReportKind("bogus"), domain.ReportRangeToday); !errors.Is(err, domain.ErrUnknownReport) {
			t.Fatalf("Report(bogus) error = %v, want ErrUnknownReport", err)
		}

		boom := errors.New("analytics timeout")
		if _, err := adminapp.NewReportService(&stubReportStore{err: boom}, nil).Report(t.Context(), domain.ReportRevenue, domain.ReportRangeToday); !errors.Is(err, boom) {
			t.Fatalf("Report() error = %v, want %v", err, boom)
		}
	})
}
