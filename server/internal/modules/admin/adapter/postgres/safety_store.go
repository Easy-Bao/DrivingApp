package postgres

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	creditpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/adapter/postgres"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
)

var _ adminapp.SafetyStore = (*StatsReader)(nil)

func (reader *StatsReader) cancellationReviews(
	ctx context.Context,
	rideIDs []int32,
) (map[int32]domain.CancellationReview, error) {
	reviews := map[int32]domain.CancellationReview{}
	if len(rideIDs) == 0 {
		return reviews, nil
	}
	rows, err := reader.queries.ListAdminCancellationReviews(ctx, rideIDs)
	if err != nil {
		return nil, fmt.Errorf("read cancellation reviews: %w", err)
	}
	for _, row := range rows {
		reviews[row.RideID] = domain.CancellationReview{
			Responsibility: row.Responsibility,
			Note:           row.Note,
			ReviewerName:   row.ReviewerName,
			ReviewedAt:     row.CreatedAt.Time,
		}
	}
	return reviews, nil
}

func (reader *StatsReader) ReviewCancellation(
	ctx context.Context,
	rideID int,
	adminID int,
	responsibility string,
	note string,
) error {
	if err := reader.validate(); err != nil {
		return err
	}
	dbAdminID, err := pgutil.ToPositiveInt32(adminID, "admin id")
	if err != nil {
		return errors.New("review cancellation: admin is required")
	}
	id, err := pgutil.ToPositiveInt32(rideID, "ride id")
	if err != nil {
		return domain.ErrTripNotFound
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin cancellation review: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := reader.queries.WithTx(transaction)
	if _, err := queries.ReviewCancelledRide(ctx, databasepostgres.ReviewCancelledRideParams{
		Responsibility: responsibility,
		RideID:         id,
	}); err != nil {
		if !errors.Is(err, pgx.ErrNoRows) {
			return fmt.Errorf("update cancellation responsibility: %w", err)
		}
		exists, existsErr := queries.RideExists(ctx, id)
		if existsErr != nil {
			return fmt.Errorf("check trip: %w", existsErr)
		}
		if !exists {
			return domain.ErrTripNotFound
		}
		return domain.ErrTripNotCancelled
	}
	if err := queries.CreateRideEvent(ctx, databasepostgres.CreateRideEventParams{
		RideID:         id,
		ActorID:        dbAdminID,
		EventType:      domain.CancellationReviewedEvent,
		FromStatus:     "cancelled",
		ToStatus:       "cancelled",
		Responsibility: responsibility,
		Details:        note,
		RequestID:      "admin-review-" + rand.Text(),
	}); err != nil {
		return fmt.Errorf("record cancellation review: %w", err)
	}
	if err := creditpostgres.SettleCancellationReview(ctx, queries, rideID, responsibility); err != nil {
		return fmt.Errorf("settle reviewed cancellation credits: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit cancellation review: %w", err)
	}
	return nil
}

func (reader *StatsReader) SafetyReports(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.SafetyReport, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminSafetyReports(ctx, databasepostgres.ListAdminSafetyReportsParams{
		CursorAt:   cursorAt,
		CursorRank: listCursorRank(query),
		CursorID:   cursorID,
		Search:     query.SearchPattern(),
		SearchID:   query.SearchRecordID(),
		RowLimit:   clampRowLimit(limit, adminapp.SafetyListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read safety reports: %w", err)
	}
	reports := make([]domain.SafetyReport, 0, len(rows))
	for _, row := range rows {
		reports = append(reports, domain.SafetyReport{
			ID:           int(row.ID),
			RideID:       int(row.RideID),
			Reference:    row.BookingReference,
			ReporterRole: row.ReporterRole,
			Category:     row.Category,
			Severity:     row.Severity,
			Description:  row.Description,
			Status:       row.Status,
			SubmittedAt:  row.CreatedAt.Time,
			Reporter:     domain.TripParty{ID: int(row.ReporterID), Name: row.ReporterName, Phone: row.ReporterPhone},
			Reported:     domain.TripParty{ID: int(row.ReportedUserID), Name: row.ReportedName, Phone: row.ReportedPhone},
			Pickup:       row.PickupName,
			Dropoff:      row.DropoffName,
			ReviewNote:   row.ReviewNote,
			ReviewedAt:   pgutil.OptionalTime(row.ReviewedAt),
			ReviewerName: row.ReviewerName,
		})
	}
	return reports, nil
}

func (reader *StatsReader) ReviewSafetyReport(
	ctx context.Context,
	reportID int,
	adminID int,
	status string,
	note string,
	at time.Time,
) error {
	if err := reader.validate(); err != nil {
		return err
	}
	dbReportID, err := pgutil.ToPositiveInt32(reportID, "safety report id")
	if err != nil {
		return domain.ErrSafetyReportNotFound
	}
	reviewedBy, err := optionalAdminID(adminID)
	if err != nil {
		return err
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin safety review: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := reader.queries.WithTx(transaction)
	if _, err := queries.UpdateRideReportStatus(ctx, databasepostgres.UpdateRideReportStatusParams{
		Status: status,
		ID:     dbReportID,
	}); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.ErrSafetyReportNotFound
		}
		return fmt.Errorf("update safety report: %w", err)
	}
	if err := queries.RecordRideReportReview(ctx, databasepostgres.RecordRideReportReviewParams{
		ReportID:   dbReportID,
		Note:       note,
		ReviewedBy: reviewedBy,
		ReviewedAt: pgutil.ToTimestamptz(at),
	}); err != nil {
		return fmt.Errorf("record safety review: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit safety review: %w", err)
	}
	return nil
}

func (reader *StatsReader) EmergencyStops(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.EmergencyStop, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminEmergencyStops(ctx, databasepostgres.ListAdminEmergencyStopsParams{
		CursorAt:   cursorAt,
		CursorRank: listCursorRank(query),
		CursorID:   cursorID,
		Search:     query.SearchPattern(),
		SearchID:   query.SearchRecordID(),
		RowLimit:   clampRowLimit(limit, adminapp.SafetyListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read emergency stops: %w", err)
	}
	stops := make([]domain.EmergencyStop, 0, len(rows))
	for _, row := range rows {
		stops = append(stops, domain.EmergencyStop{
			ID:                row.ID,
			RideID:            int(row.RideID),
			Reference:         row.BookingReference,
			Reason:            row.Reason,
			Details:           row.Details,
			FromStatus:        row.FromStatus,
			TriggeredAt:       row.CreatedAt.Time,
			TriggeredByName:   row.ActorName,
			TriggeredByRole:   row.ActorRole,
			Passenger:         domain.TripParty{Name: row.PassengerName, Phone: row.PassengerPhone},
			Driver:            domain.TripParty{Name: row.DriverName, Phone: row.DriverPhone},
			PlateNumber:       row.PlateNumber,
			VehicleType:       row.VehicleType,
			Pickup:            tripPlace(row.PickupName, row.PickupLatitude, row.PickupLongitude),
			Dropoff:           tripPlace(row.DropoffName, row.DropoffLatitude, row.DropoffLongitude),
			ResolutionSummary: row.ResolutionSummary,
			ResolvedAt:        pgutil.OptionalTime(row.ResolvedAt),
			ResolverName:      row.ResolverName,
		})
	}
	return stops, nil
}

func (reader *StatsReader) ResolveEmergencyStop(
	ctx context.Context,
	eventID int64,
	adminID int,
	summary string,
	at time.Time,
) error {
	if err := reader.validate(); err != nil {
		return err
	}
	resolvedBy, err := optionalAdminID(adminID)
	if err != nil {
		return err
	}
	_, err = reader.queries.ResolveEmergencyStop(ctx, databasepostgres.ResolveEmergencyStopParams{
		Summary:    summary,
		ResolvedBy: resolvedBy,
		ResolvedAt: pgutil.ToTimestamptz(at),
		EventID:    eventID,
	})
	if err == nil {
		return nil
	}
	if !errors.Is(err, pgx.ErrNoRows) {
		return fmt.Errorf("record emergency resolution: %w", err)
	}
	exists, existsErr := reader.queries.EmergencyStopExists(ctx, eventID)
	if existsErr != nil {
		return fmt.Errorf("check emergency stop: %w", existsErr)
	}
	if !exists {
		return domain.ErrEmergencyNotFound
	}
	return domain.ErrEmergencyAlreadyResolved
}
