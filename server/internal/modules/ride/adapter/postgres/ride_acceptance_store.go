package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	creditpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/adapter/postgres"
	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

const (
	_rideAcceptanceStatementTimeout = 3 * time.Second
)

func (repository *RideRepository) AcceptRide(ctx context.Context, rideID, driverID int) (domain.Ride, error) {
	if err := repository.validateNativeReadRepository(); err != nil {
		return domain.Ride{}, err
	}
	dbRideID, err := pgutil.ToPositiveInt32(rideID, "ride id")
	if err != nil {
		return domain.Ride{}, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return domain.Ride{}, err
	}

	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.Ride{}, fmt.Errorf("begin ride acceptance transaction: %w", err)
	}
	defer func() {
		platformdatabase.Rollback(ctx, transaction)
	}()
	if _, err := transaction.Exec(
		ctx,
		"SELECT set_config('statement_timeout', $1, true)",
		_rideAcceptanceStatementTimeout.String(),
	); err != nil {
		return domain.Ride{}, fmt.Errorf("configure ride acceptance statement timeout: %w", err)
	}

	transactionQueries := repository.queries.WithTx(transaction)
	profile, err := transactionQueries.LockOnlineDriverProfileForBidding(
		ctx,
		databasepostgres.LockOnlineDriverProfileForBiddingParams{
			UserID:                     dbDriverID,
			OnlineCutoff:               repository.onlinePresenceCutoff(),
			AllowUnverifiedTestDrivers: repository.allowUnverifiedTestDrivers,
		},
	)
	if err != nil {
		return domain.Ride{}, driverUnavailableError(
			"lock online driver profile for ride acceptance",
			err,
			domain.ErrDriverUnavailable,
		)
	}
	trip, err := transactionQueries.LockRequestedRideForAcceptance(ctx, dbRideID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			if _, lookupErr := transactionQueries.GetRideByID(ctx, dbRideID); lookupErr != nil {
				if errors.Is(lookupErr, pgx.ErrNoRows) {
					return domain.Ride{}, domain.ErrRideNotFound
				}
				return domain.Ride{}, fmt.Errorf("check ride existence for acceptance: %w", lookupErr)
			}
			return domain.Ride{}, domain.ErrInvalidStatusTransition
		}
		return domain.Ride{}, fmt.Errorf("find requested ride: %w", err)
	}
	seatsTaken, err := transactionQueries.CountDriverSeatsTaken(
		ctx,
		pgtype.Int4{Int32: profile.UserID, Valid: true},
	)
	if err != nil {
		return domain.Ride{}, fmt.Errorf("count driver seats taken: %w", err)
	}
	freeSeats := domain.FreeSeats(seatsTaken)
	if trip.PassengerCount > freeSeats {
		return domain.Ride{}, domain.ErrDriverCapacityReached
	}
	settlement, err := domain.NewSettlementSnapshot(
		trip.FareAmount,
		repository.commissionBPS(),
	)
	if err != nil {
		return domain.Ride{}, err
	}
	updatedRide, err := transactionQueries.AcceptRideFromRequest(ctx, databasepostgres.AcceptRideFromRequestParams{
		ID:           trip.ID,
		DriverID:     pgtype.Int4{Int32: profile.UserID, Valid: true},
		DriverName:   pgutil.ToText(profile.Name),
		VehicleType:  pgutil.ToText(profile.VehicleType),
		PlateNumber:  pgutil.ToText(profile.PlateNumber),
		DriverRating: rideRating(profile.Rating),
	})
	if err != nil {
		return domain.Ride{}, driverActiveRideConflictError("accept ride", err)
	}
	if _, err := creditpostgres.ApplyEntry(
		ctx,
		transactionQueries,
		creditdomain.BookingFeeEntry(int(profile.UserID), int(updatedRide.ID)),
	); err != nil {
		return domain.Ride{}, fmt.Errorf("charge driver booking fee: %w", err)
	}
	settlementRecord, err := transactionQueries.CreateRideSettlement(ctx, databasepostgres.CreateRideSettlementParams{
		RideID:             updatedRide.ID,
		GrossFare:          settlement.FareAmount,
		CommissionBps:      pgtype.Int4{Int32: int32(settlement.CommissionBPS), Valid: true},
		CommissionAmount:   settlement.CommissionAmount,
		DriverPayoutAmount: settlement.DriverPayoutAmount,
	})
	if err != nil {
		return domain.Ride{}, fmt.Errorf("create ride settlement: %w", err)
	}
	if _, err := transactionQueries.RejectDriverPendingBidOffers(
		ctx,
		databasepostgres.RejectDriverPendingBidOffersParams{
			DriverID:  profile.UserID,
			FreeSeats: freeSeats - trip.PassengerCount,
		},
	); err != nil {
		return domain.Ride{}, fmt.Errorf("reject driver's outstanding offers: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Ride{}, fmt.Errorf("commit ride acceptance transaction: %w", err)
	}
	ride, err := fromPostgresRideProjection(
		updatedRide,
		rideSettlementProjectionFromRecord(settlementRecord),
	)
	if err != nil {
		return domain.Ride{}, fmt.Errorf("map accepted ride: %w", err)
	}
	return ride, nil
}
