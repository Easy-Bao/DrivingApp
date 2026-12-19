package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const (
	ReportDriverLimit         = 200
	DocumentExpiryMonthsAhead = 6
)

type ReportStore interface {
	TripsByDay(ctx context.Context, window domain.ReportWindow) ([]domain.TripDayRow, error)
	RevenueByDay(ctx context.Context, window domain.ReportWindow) ([]domain.RevenueDayRow, error)
	DriverPerformance(ctx context.Context, window domain.ReportWindow, limit int) ([]domain.DriverPerformanceRow, error)
	RiderCohorts(ctx context.Context, window domain.ReportWindow) ([]domain.RiderCohortRow, error)
	Cancellations(ctx context.Context, window domain.ReportWindow) ([]domain.CancellationRow, error)
	PeakHours(ctx context.Context, window domain.ReportWindow) ([]domain.PeakHourRow, error)
	DocumentExpiry(ctx context.Context, until time.Time) ([]domain.DocumentExpiryRow, error)
}

type ReportService struct {
	store    ReportStore
	location *time.Location
	now      func() time.Time
}

func NewReportService(store ReportStore, location *time.Location) *ReportService {
	if location == nil {
		location = time.UTC
	}
	return &ReportService{store: store, location: location, now: time.Now}
}

func (service *ReportService) WithClock(now func() time.Time) *ReportService {
	service.now = now
	return service
}

func (service *ReportService) Report(
	ctx context.Context,
	kind domain.ReportKind,
	reportRange domain.ReportRange,
) (domain.Report, error) {
	if service == nil || service.store == nil {
		return domain.Report{}, fmt.Errorf("build %s report: %w", kind, errStoreNotConfigured)
	}
	now := service.now()
	start, end := reportRange.Bounds(now, service.location)
	window := domain.ReportWindow{Range: reportRange, Start: start, End: end, Timezone: service.location.String()}
	report := domain.Report{Kind: kind, Window: window}
	var err error
	switch kind {
	case domain.ReportTrips:
		report.Trips, err = service.store.TripsByDay(ctx, window)
	case domain.ReportRevenue:
		report.Revenue, err = service.store.RevenueByDay(ctx, window)
	case domain.ReportDrivers:
		report.Drivers, err = service.store.DriverPerformance(ctx, window, ReportDriverLimit)
	case domain.ReportRiders:
		report.Riders, err = service.store.RiderCohorts(ctx, window)
	case domain.ReportCancellations:
		report.Cancellations, err = service.store.Cancellations(ctx, window)
	case domain.ReportPeakHours:
		report.PeakHours, err = service.store.PeakHours(ctx, window)
	case domain.ReportDocumentExpiry:
		local := now.In(service.location)
		until := time.Date(local.Year(), local.Month()+DocumentExpiryMonthsAhead, 1, 0, 0, 0, 0, service.location)
		report.DocumentExpiry, err = service.store.DocumentExpiry(ctx, until)
	default:
		return domain.Report{}, domain.ErrUnknownReport
	}
	if err != nil {
		return domain.Report{}, fmt.Errorf("build %s report: %w", kind, err)
	}
	return report, nil
}
