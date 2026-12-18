package postgres

import (
	"context"
	"fmt"
	"strings"
	"time"

	ports "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

var (
	_ ports.RideHistoryReader          = (*RideRepository)(nil)
	_ ports.RecentPassengerRidesReader = (*RideRepository)(nil)
)

func (repository *RideRepository) DriverTrips(
	ctx context.Context,
	driverID int,
	history domain.TripHistoryQuery,
) ([]domain.Ride, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return nil, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return nil, err
	}
	limit, err := pgutil.ToNonNegativeInt32(history.Limit+1, "trip history limit")
	if err != nil {
		return nil, err
	}
	offset, err := pgutil.ToNonNegativeInt32(history.Offset, "trip history offset")
	if err != nil {
		return nil, err
	}
	beforeID, err := pgutil.ToNonNegativeInt32(history.BeforeID, "trip history cursor id")
	if err != nil {
		return nil, err
	}
	items, err := repository.queries.ListDriverRides(ctx, databasepostgres.ListDriverRidesParams{
		DriverID:        pgtype.Int4{Int32: dbDriverID, Valid: true},
		ActiveOnly:      history.ActiveOnly,
		Status:          historyStatus(history.TripHistoryFilter),
		CreatedFrom:     optionalTimestamp(history.CreatedFrom),
		CreatedBefore:   optionalTimestamp(history.CreatedBefore),
		SearchPattern:   historySearch(history.TripHistoryFilter),
		Offset:          offset,
		Limit:           limit,
		BeforeCreatedAt: pgtype.Timestamptz{Time: history.BeforeCreatedAt, Valid: !history.BeforeCreatedAt.IsZero()},
		BeforeID:        beforeID,
	})
	if err != nil {
		return nil, fmt.Errorf("list driver rides: %w", err)
	}

	result := make([]domain.Ride, 0, len(items))
	for _, item := range items {
		ride, mappingErr := fromPostgresDriverRide(item)
		if mappingErr != nil {
			return nil, fmt.Errorf("map driver trip: %w", mappingErr)
		}
		result = append(result, ride)
	}
	return result, nil
}

func (repository *RideRepository) PassengerRides(
	ctx context.Context,
	passengerID int,
	history domain.TripHistoryQuery,
) ([]domain.Ride, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return nil, err
	}
	dbPassengerID, err := pgutil.ToPositiveInt32(passengerID, "passenger id")
	if err != nil {
		return nil, err
	}
	limit, err := pgutil.ToNonNegativeInt32(history.Limit+1, "trip history limit")
	if err != nil {
		return nil, err
	}
	offset, err := pgutil.ToNonNegativeInt32(history.Offset, "trip history offset")
	if err != nil {
		return nil, err
	}
	beforeID, err := pgutil.ToNonNegativeInt32(history.BeforeID, "trip history cursor id")
	if err != nil {
		return nil, err
	}
	items, err := repository.queries.ListPassengerRides(ctx, databasepostgres.ListPassengerRidesParams{
		PassengerID:     dbPassengerID,
		Status:          historyStatus(history.TripHistoryFilter),
		CreatedFrom:     optionalTimestamp(history.CreatedFrom),
		CreatedBefore:   optionalTimestamp(history.CreatedBefore),
		SearchPattern:   historySearch(history.TripHistoryFilter),
		Offset:          offset,
		Limit:           limit,
		BeforeCreatedAt: pgtype.Timestamptz{Time: history.BeforeCreatedAt, Valid: !history.BeforeCreatedAt.IsZero()},
		BeforeID:        beforeID,
	})
	if err != nil {
		return nil, fmt.Errorf("list passenger rides: %w", err)
	}

	result := make([]domain.Ride, 0, len(items))
	for _, item := range items {
		ride, mappingErr := fromPostgresPassengerRide(item)
		if mappingErr != nil {
			return nil, fmt.Errorf("map passenger ride: %w", mappingErr)
		}
		result = append(result, ride)
	}
	return result, nil
}

func historyStatus(filter domain.TripHistoryFilter) pgtype.Text {
	return pgtype.Text{String: string(filter.Status), Valid: filter.Status != ""}
}

func historySearch(filter domain.TripHistoryFilter) pgtype.Text {
	pattern := filter.SearchPattern()
	return pgtype.Text{String: pattern, Valid: pattern != ""}
}

func optionalTimestamp(value time.Time) pgtype.Timestamptz {
	return pgtype.Timestamptz{Time: value, Valid: !value.IsZero()}
}

func (repository *RideRepository) PassengerRecentRides(
	ctx context.Context,
	passengerID, limit int,
) ([]domain.Ride, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return nil, err
	}
	dbPassengerID, err := pgutil.ToPositiveInt32(passengerID, "passenger id")
	if err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToNonNegativeInt32(limit, "recent rides limit")
	if err != nil {
		return nil, err
	}
	items, err := repository.queries.ListRecentPassengerRides(ctx, databasepostgres.ListRecentPassengerRidesParams{
		PassengerID: dbPassengerID,
		Limit:       dbLimit,
	})
	if err != nil {
		return nil, fmt.Errorf("list recent passenger rides: %w", err)
	}

	result := make([]domain.Ride, 0, len(items))
	for _, item := range items {
		ride, mappingErr := fromPostgresRecentPassengerRide(item)
		if mappingErr != nil {
			return nil, fmt.Errorf("map recent passenger ride: %w", mappingErr)
		}
		result = append(result, ride)
	}
	return result, nil
}

func fromPostgresDriverRide(item databasepostgres.ListDriverRidesRow) (domain.Ride, error) {
	ride, err := fromPostgresRideProjection(item.Ride, rideSettlementProjection{
		PaymentStatus:      item.PaymentStatus,
		CashReceivedAmount: item.CashReceivedAmount,
		CashChangeAmount:   item.CashChangeAmount,
		CashOutcome:        item.CashOutcome,
		CashSettled:        item.CashSettled,
		CommissionBps:      item.CommissionBps,
		CommissionAmount:   item.CommissionAmount,
		DriverPayoutAmount: item.DriverPayoutAmount,
	})
	if err != nil {
		return domain.Ride{}, err
	}
	ride.PassengerName = item.PassengerName
	ride.PassengerPhone = item.PassengerPhone
	if item.PassengerRating.Valid {
		ride.PassengerRating = item.PassengerRating.Float64
	}
	if item.PassengerFeedback.Valid {
		ride.PassengerFeedback = strings.TrimSpace(item.PassengerFeedback.String)
	}
	return ride, nil
}

func fromPostgresPassengerRide(item databasepostgres.ListPassengerRidesRow) (domain.Ride, error) {
	return fromPostgresRideWithDriverProfile(
		item.Ride,
		rideSettlementProjection{
			PaymentStatus:      item.PaymentStatus,
			CashReceivedAmount: item.CashReceivedAmount,
			CashChangeAmount:   item.CashChangeAmount,
			CashOutcome:        item.CashOutcome,
			CashSettled:        item.CashSettled,
			CommissionBps:      item.CommissionBps,
			CommissionAmount:   item.CommissionAmount,
			DriverPayoutAmount: item.DriverPayoutAmount,
		},
		item.DriverProfileName,
		item.DriverProfileVehicleType,
		item.DriverProfilePlateNumber,
	)
}

func fromPostgresRecentPassengerRide(item databasepostgres.ListRecentPassengerRidesRow) (domain.Ride, error) {
	return fromPostgresRideWithDriverProfile(
		item.Ride,
		rideSettlementProjection{
			PaymentStatus:      item.PaymentStatus,
			CashReceivedAmount: item.CashReceivedAmount,
			CashChangeAmount:   item.CashChangeAmount,
			CashOutcome:        item.CashOutcome,
			CashSettled:        item.CashSettled,
			CommissionBps:      item.CommissionBps,
			CommissionAmount:   item.CommissionAmount,
			DriverPayoutAmount: item.DriverPayoutAmount,
		},
		item.DriverProfileName,
		item.DriverProfileVehicleType,
		item.DriverProfilePlateNumber,
	)
}

func fromPostgresRideWithDriverProfile(
	item databasepostgres.Ride,
	projection rideSettlementProjection,
	driverName, vehicleType, plateNumber string,
) (domain.Ride, error) {
	ride, err := fromPostgresRideProjection(item, projection)
	if err != nil {
		return domain.Ride{}, err
	}
	if ride.DriverName == "" {
		ride.DriverName = driverName
	}
	if ride.VehicleType == "" {
		ride.VehicleType = vehicleType
	}
	if ride.PlateNumber == "" {
		ride.PlateNumber = plateNumber
	}
	return ride, nil
}
