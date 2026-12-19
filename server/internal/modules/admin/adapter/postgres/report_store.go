package postgres

import (
	"context"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.ReportStore = (*StatsReader)(nil)

func reportDate(value pgtype.Date) time.Time {
	if !value.Valid {
		return time.Time{}
	}
	return value.Time
}

func (reader *StatsReader) TripsByDay(ctx context.Context, window domain.ReportWindow) ([]domain.TripDayRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportTripsByDay(ctx, databasepostgres.ReportTripsByDayParams{
		Tz: window.Timezone, RangeStart: pgutil.ToTimestamptz(window.Start), RangeEnd: pgutil.ToTimestamptz(window.End),
	})
	if err != nil {
		return nil, fmt.Errorf("read trips by day: %w", err)
	}
	result := make([]domain.TripDayRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.TripDayRow{
			Day: reportDate(row.Day), Requested: row.Requested, Completed: row.Completed,
			Cancelled: row.Cancelled, DistanceKm: row.DistanceKm, CompletedFares: row.CompletedFares,
		})
	}
	return result, nil
}

func (reader *StatsReader) RevenueByDay(ctx context.Context, window domain.ReportWindow) ([]domain.RevenueDayRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportRevenueByDay(ctx, databasepostgres.ReportRevenueByDayParams{
		Tz: window.Timezone, RangeStart: pgutil.ToTimestamptz(window.Start), RangeEnd: pgutil.ToTimestamptz(window.End),
	})
	if err != nil {
		return nil, fmt.Errorf("read revenue by day: %w", err)
	}
	result := make([]domain.RevenueDayRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.RevenueDayRow{
			Day: reportDate(row.Day), Completed: row.Completed, Paid: row.Paid, GrossPaid: row.GrossPaid,
			Commission: row.Commission, DriverPayout: row.DriverPayout, Unconfirmed: row.Unconfirmed,
		})
	}
	return result, nil
}

func (reader *StatsReader) DriverPerformance(
	ctx context.Context,
	window domain.ReportWindow,
	limit int,
) ([]domain.DriverPerformanceRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportDriverPerformance(ctx, databasepostgres.ReportDriverPerformanceParams{
		RowLimit: clampRowLimit(limit, adminapp.ReportDriverLimit), RangeStart: pgutil.ToTimestamptz(window.Start), RangeEnd: pgutil.ToTimestamptz(window.End),
	})
	if err != nil {
		return nil, fmt.Errorf("read driver performance: %w", err)
	}
	result := make([]domain.DriverPerformanceRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.DriverPerformanceRow{
			DriverID: int(row.ID), Name: row.Name, PlateNumber: row.PlateNumber, Completed: row.Completed,
			DriverCancelled: row.DriverCancelled, CompletedFares: row.CompletedFares, Offers: row.Offers,
			OffersWon: row.OffersWon, Rating: row.Rating, Ratings: row.Ratings,
		})
	}
	return result, nil
}

func (reader *StatsReader) RiderCohorts(ctx context.Context, window domain.ReportWindow) ([]domain.RiderCohortRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportRiderCohorts(ctx, databasepostgres.ReportRiderCohortsParams{
		Tz: window.Timezone, RangeStart: pgutil.ToTimestamptz(window.Start), RangeEnd: pgutil.ToTimestamptz(window.End),
	})
	if err != nil {
		return nil, fmt.Errorf("read rider cohorts: %w", err)
	}
	result := make([]domain.RiderCohortRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.RiderCohortRow{
			Cohort: reportDate(row.Cohort), Riders: row.Riders, ActiveRiders: row.ActiveRiders,
			Completed: row.Completed, Cancelled: row.Cancelled, Spend: row.Spend,
		})
	}
	return result, nil
}

func (reader *StatsReader) Cancellations(ctx context.Context, window domain.ReportWindow) ([]domain.CancellationRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportCancellations(ctx, databasepostgres.ReportCancellationsParams{
		RangeStart: pgutil.ToTimestamptz(window.Start), RangeEnd: pgutil.ToTimestamptz(window.End),
	})
	if err != nil {
		return nil, fmt.Errorf("read cancellations: %w", err)
	}
	result := make([]domain.CancellationRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.CancellationRow{
			Reason: row.Reason, CancelledBy: row.CancelledBy, Responsibility: row.Responsibility,
			Cancellations: row.Cancellations, LostFares: row.LostFares,
		})
	}
	return result, nil
}

func (reader *StatsReader) PeakHours(ctx context.Context, window domain.ReportWindow) ([]domain.PeakHourRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportPeakHours(ctx, databasepostgres.ReportPeakHoursParams{
		Tz: window.Timezone, RangeStart: pgutil.ToTimestamptz(window.Start), RangeEnd: pgutil.ToTimestamptz(window.End),
	})
	if err != nil {
		return nil, fmt.Errorf("read peak hours: %w", err)
	}
	result := make([]domain.PeakHourRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.PeakHourRow{
			Hour: int(row.Hour), Requested: row.Requested, Completed: row.Completed,
			Cancelled: row.Cancelled, AverageFare: row.AverageFare,
		})
	}
	return result, nil
}

func (reader *StatsReader) DocumentExpiry(ctx context.Context, until time.Time) ([]domain.DocumentExpiryRow, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ReportDocumentExpiry(ctx, pgtype.Date{
		Time: time.Date(until.Year(), until.Month(), until.Day(), 0, 0, 0, 0, time.UTC), Valid: true,
	})
	if err != nil {
		return nil, fmt.Errorf("read document expiry: %w", err)
	}
	result := make([]domain.DocumentExpiryRow, 0, len(rows))
	for _, row := range rows {
		result = append(result, domain.DocumentExpiryRow{
			Month: reportDate(row.Month), DocumentType: row.DocumentType, Documents: row.Documents,
		})
	}
	return result, nil
}
