package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	ports "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ ports.LostItemStore = (*RideRepository)(nil)

const (
	lostItemDriverNoticeTitle = "A passenger left an item"
	lostItemDriverNoticeBody  = "A passenger reported an item left in your vehicle. Check and reply in Notifications."
)

func (repository *RideRepository) CreateLostItemReport(
	ctx context.Context,
	rideID, passengerID int,
	description string,
	completedAfter time.Time,
) (domain.LostItemReport, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return domain.LostItemReport{}, err
	}
	dbRideID, err := pgutil.ToPositiveInt32(rideID, "ride id")
	if err != nil {
		return domain.LostItemReport{}, domain.ErrLostItemNotAllowed
	}
	dbPassengerID, err := pgutil.ToPositiveInt32(passengerID, "passenger id")
	if err != nil {
		return domain.LostItemReport{}, domain.ErrLostItemNotAllowed
	}

	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("begin lost item report transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)

	queries := repository.queries.WithTx(transaction)
	item, err := queries.CreateLostItemReport(ctx, databasepostgres.CreateLostItemReportParams{
		Description:    description,
		RideID:         dbRideID,
		PassengerID:    dbPassengerID,
		CompletedAfter: pgutil.ToTimestamptz(completedAfter),
	})
	if errors.Is(err, pgx.ErrNoRows) {
		_, lookupErr := queries.GetLostItemReportByRide(ctx, databasepostgres.GetLostItemReportByRideParams{
			RideID: dbRideID,
			UserID: dbPassengerID,
		})
		switch {
		case lookupErr == nil:
			return domain.LostItemReport{}, domain.ErrLostItemAlreadyReported
		case errors.Is(lookupErr, pgx.ErrNoRows):
			return domain.LostItemReport{}, domain.ErrLostItemNotAllowed
		default:
			return domain.LostItemReport{}, fmt.Errorf("check existing lost item report: %w", lookupErr)
		}
	}
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("create lost item report: %w", err)
	}
	if err := queries.NotifyLostItemReport(ctx, databasepostgres.NotifyLostItemReportParams{
		UserID: item.DriverID,
		Title:  lostItemDriverNoticeTitle,
		Body:   lostItemDriverNoticeBody,
	}); err != nil {
		return domain.LostItemReport{}, fmt.Errorf("notify driver of lost item report: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.LostItemReport{}, fmt.Errorf("commit lost item report: %w", err)
	}
	return fromPostgresLostItemReport(item), nil
}

func (repository *RideRepository) LostItemReportForRide(
	ctx context.Context,
	rideID, userID int,
) (domain.LostItemReport, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return domain.LostItemReport{}, err
	}
	dbRideID, err := pgutil.ToPositiveInt32(rideID, "ride id")
	if err != nil {
		return domain.LostItemReport{}, domain.ErrLostItemNotFound
	}
	dbUserID, err := pgutil.ToPositiveInt32(userID, "user id")
	if err != nil {
		return domain.LostItemReport{}, domain.ErrLostItemNotFound
	}
	row, err := repository.queries.GetLostItemReportByRide(ctx, databasepostgres.GetLostItemReportByRideParams{
		RideID: dbRideID,
		UserID: dbUserID,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.LostItemReport{}, domain.ErrLostItemNotFound
	}
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("get lost item report: %w", err)
	}
	report := fromPostgresLostItemReport(databasepostgres.LostItemReport{
		ID: row.ID, RideID: row.RideID, PassengerID: row.PassengerID, DriverID: row.DriverID,
		Description: row.Description, Status: row.Status, DriverNote: row.DriverNote,
		CreatedAt: row.CreatedAt, RespondedAt: row.RespondedAt,
	})
	report.PickupName = row.PickupName
	report.DropoffName = row.DropoffName
	report.CompletedAt = formatLostItemTime(row.CompletedAt)
	return report, nil
}

func (repository *RideRepository) PendingDriverLostItemReports(
	ctx context.Context,
	driverID int,
) ([]domain.LostItemReport, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return nil, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return nil, domain.ErrUnauthorizedRide
	}
	rows, err := repository.queries.ListDriverPendingLostItemReports(ctx, dbDriverID)
	if err != nil {
		return nil, fmt.Errorf("list pending lost item reports: %w", err)
	}
	reports := make([]domain.LostItemReport, 0, len(rows))
	for _, row := range rows {
		report := fromPostgresLostItemReport(databasepostgres.LostItemReport{
			ID: row.ID, RideID: row.RideID, PassengerID: row.PassengerID, DriverID: row.DriverID,
			Description: row.Description, Status: row.Status, DriverNote: row.DriverNote,
			CreatedAt: row.CreatedAt, RespondedAt: row.RespondedAt,
		})
		report.PickupName = row.PickupName
		report.DropoffName = row.DropoffName
		report.CompletedAt = formatLostItemTime(row.CompletedAt)
		reports = append(reports, report)
	}
	return reports, nil
}

func (repository *RideRepository) RespondLostItemReport(
	ctx context.Context,
	reportID, driverID int,
	status domain.LostItemStatus,
	note string,
) (domain.LostItemReport, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return domain.LostItemReport{}, err
	}
	dbReportID, err := pgutil.ToPositiveInt32(reportID, "lost item report id")
	if err != nil {
		return domain.LostItemReport{}, domain.ErrLostItemNotFound
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return domain.LostItemReport{}, domain.ErrLostItemNotFound
	}

	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("begin lost item response transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)

	queries := repository.queries.WithTx(transaction)
	item, err := queries.RespondLostItemReport(ctx, databasepostgres.RespondLostItemReportParams{
		Status:     string(status),
		DriverNote: note,
		ID:         dbReportID,
		DriverID:   dbDriverID,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		_, lookupErr := queries.GetDriverLostItemReport(ctx, databasepostgres.GetDriverLostItemReportParams{
			ID:       dbReportID,
			DriverID: dbDriverID,
		})
		switch {
		case lookupErr == nil:
			return domain.LostItemReport{}, domain.ErrLostItemAlreadyAnswered
		case errors.Is(lookupErr, pgx.ErrNoRows):
			return domain.LostItemReport{}, domain.ErrLostItemNotFound
		default:
			return domain.LostItemReport{}, fmt.Errorf("check lost item report: %w", lookupErr)
		}
	}
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("respond to lost item report: %w", err)
	}
	title, body := domain.LostItemStatus(item.Status).PassengerNotice(item.DriverNote)
	if err := queries.NotifyLostItemReport(ctx, databasepostgres.NotifyLostItemReportParams{
		UserID: item.PassengerID,
		Title:  title,
		Body:   body,
	}); err != nil {
		return domain.LostItemReport{}, fmt.Errorf("notify passenger of lost item response: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.LostItemReport{}, fmt.Errorf("commit lost item response: %w", err)
	}
	return fromPostgresLostItemReport(item), nil
}

func fromPostgresLostItemReport(item databasepostgres.LostItemReport) domain.LostItemReport {
	return domain.LostItemReport{
		ID:          int(item.ID),
		RideID:      int(item.RideID),
		PassengerID: int(item.PassengerID),
		DriverID:    int(item.DriverID),
		Description: item.Description,
		Status:      domain.LostItemStatus(item.Status),
		DriverNote:  item.DriverNote,
		CreatedAt:   formatLostItemTime(item.CreatedAt),
		RespondedAt: formatLostItemTime(item.RespondedAt),
	}
}

func formatLostItemTime(value pgtype.Timestamptz) string {
	if !value.Valid {
		return ""
	}
	return value.Time.UTC().Format(time.RFC3339)
}
