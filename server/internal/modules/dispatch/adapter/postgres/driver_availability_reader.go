package postgres

import (
	"context"
	"errors"
	"fmt"
	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"math"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
)

var _ app.DriverAvailabilityReader = (*Store)(nil)

func (store *Store) OnlineDrivers(
	ctx context.Context,
	driverIDs []int,
) ([]dispatchdomain.OnlineDriver, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbDriverIDs, err := pgutil.ToPositiveInt32s(driverIDs, "driver id")
	if err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToPositiveInt32(len(driverIDs), "driver availability limit")
	if err != nil {
		return nil, err
	}

	items, err := store.queries.ListOnlineDrivers(ctx, databasepostgres.ListOnlineDriversParams{
		DriverIds:                  dbDriverIDs,
		MaxActiveRides:             ridedomain.MaxActiveRidesPerDriver,
		Limit:                      dbLimit,
		OnlineCutoff:               store.onlinePresenceCutoff(),
		AllowUnverifiedTestDrivers: store.allowUnverifiedTestDrivers,
		MinCreditBalance:           creditdomain.BookingFee,
	})
	if err != nil {
		return nil, fmt.Errorf("list online drivers: %w", err)
	}

	result := make([]dispatchdomain.OnlineDriver, 0, len(items))
	for _, item := range items {
		driver, mappingErr := fromPostgresOnlineDriver(item)
		if mappingErr != nil {
			return nil, fmt.Errorf("map online driver: %w", mappingErr)
		}
		result = append(result, driver)
	}
	return result, nil
}

func (store *Store) PublicDriverSummaries(
	ctx context.Context,
	limit int,
) ([]dispatchdomain.PublicDriverSummary, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToPositiveInt32(limit, "driver summary limit")
	if err != nil {
		return nil, err
	}

	items, err := store.queries.ListPublicDriverSummaries(
		ctx,
		databasepostgres.ListPublicDriverSummariesParams{
			Limit:                      dbLimit,
			OnlineCutoff:               store.onlinePresenceCutoff(),
			AllowUnverifiedTestDrivers: store.allowUnverifiedTestDrivers,
			MinCreditBalance:           creditdomain.BookingFee,
		},
	)
	if err != nil {
		return nil, fmt.Errorf("list public driver summaries: %w", err)
	}

	result := make([]dispatchdomain.PublicDriverSummary, 0, len(items))
	for _, item := range items {
		result = append(result, fromPostgresPublicDriverSummary(item))
	}
	return result, nil
}

func fromPostgresOnlineDriver(item databasepostgres.ListOnlineDriversRow) (dispatchdomain.OnlineDriver, error) {
	onboardPassengerCount, err := toNativeDriverAvailabilityCount(item.OnboardPassengerCount)
	if err != nil {
		return dispatchdomain.OnlineDriver{}, fmt.Errorf("map onboard passenger count: %w", err)
	}
	return dispatchdomain.OnlineDriver{
		ID:                    int(item.UserID),
		UserID:                int(item.UserID),
		Name:                  item.Name,
		VehicleType:           item.VehicleType,
		PlateNumber:           item.PlateNumber,
		Rating:                item.Rating,
		OnboardPassengerCount: onboardPassengerCount,
	}, nil
}

func fromPostgresPublicDriverSummary(item databasepostgres.ListPublicDriverSummariesRow) dispatchdomain.PublicDriverSummary {
	return dispatchdomain.PublicDriverSummary{
		ID:          int(item.ID),
		Name:        item.Name,
		VehicleType: item.VehicleType,
		Rating:      item.Rating,
	}
}

func toNativeDriverAvailabilityCount(value int64) (int, error) {
	if value < 0 || value > int64(math.MaxInt) {
		return 0, fmt.Errorf("onboard passenger count %d is outside native integer range", value)
	}
	return int(value), nil
}

var _ app.DriverRealtimeAccessReader = (*Store)(nil)

func (store *Store) DriverRealtimeAccess(
	ctx context.Context,
	driverID int,
) (dispatchdomain.DriverRealtimeAccess, error) {
	if err := store.validate(); err != nil {
		return dispatchdomain.DriverRealtimeAccess{}, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return dispatchdomain.DriverRealtimeAccess{}, err
	}
	row, err := store.queries.GetDriverRealtimeAccess(ctx, databasepostgres.GetDriverRealtimeAccessParams{
		UserID:                     dbDriverID,
		OnlineCutoff:               store.onlinePresenceCutoff(),
		AllowUnverifiedTestDrivers: store.allowUnverifiedTestDrivers,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return dispatchdomain.DriverRealtimeAccess{}, nil
	}
	if err != nil {
		return dispatchdomain.DriverRealtimeAccess{}, fmt.Errorf("load driver realtime access: %w", err)
	}
	return dispatchdomain.DriverRealtimeAccess{Allowed: row.Allowed, Online: row.Allowed && row.Online}, nil
}
