//go:build integration

package ride_test

import (
	"context"
	"testing"
	"time"

	adminpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/adapter/postgres"
	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	ridelifecycle "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func TestDriverCancellationChargesPenaltyThatAdminReviewCanReturn(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 151
	const driverID = 251
	const adminID = 351
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	fixture.seedUser(t, ctx, adminID, "admin")
	fixture.setDriverCredits(t, ctx, driverID, 4)
	rideID := fixture.createRide(t, ctx, passengerID, driverID, "accepted", 2000)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})

	if _, err := service.Cancel(ctx, domain.CancellationRequest{
		RideID:  rideID,
		ActorID: driverID,
		Reason:  domain.CancellationReasonPassengerUnreachable,
	}); err != nil {
		t.Fatalf("driver cancel: %v", err)
	}
	assertDriverCredits(t, ctx, fixture, driverID, 4-creditdomain.CancellationPenalty)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries
WHERE kind = 'cancellation_penalty' AND amount = -10 AND balance_after = -6 AND ride_id = $1`, rideID, 1)

	reviews, err := adminpostgres.NewStatsReader(fixture.pool)
	if err != nil {
		t.Fatalf("create admin store: %v", err)
	}
	for range 2 {
		if err := reviews.ReviewCancellation(ctx, rideID, adminID, "passenger_fault", "Passenger stopped answering."); err != nil {
			t.Fatalf("review cancellation: %v", err)
		}
	}
	assertDriverCredits(t, ctx, fixture, driverID, 4)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries WHERE kind = 'cancellation_penalty_refund' AND ride_id = $1`, rideID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries WHERE kind = 'booking_fee_refund' AND ride_id = $1`, rideID, 0)
}

func TestSafetyCancellationIsFreeForTheDriver(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 152
	const driverID = 252
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	rideID := fixture.createRide(t, ctx, passengerID, driverID, "accepted", 2000)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})

	if _, err := service.Cancel(ctx, domain.CancellationRequest{
		RideID:  rideID,
		ActorID: driverID,
		Reason:  domain.CancellationReasonUnsafePickup,
	}); err != nil {
		t.Fatalf("driver safety cancel: %v", err)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM driver_credit_entries WHERE ride_id = $1`, rideID, 0)
}

func TestPassengerCancellationReturnsTheDriverBookingFee(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 153
	const driverID = 253
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
	accepted, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
	if err != nil {
		t.Fatalf("accept offer: %v", err)
	}
	assertDriverCredits(t, ctx, fixture, driverID, 100-creditdomain.BookingFee)

	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})
	if _, err := service.Cancel(ctx, domain.CancellationRequest{
		RideID:  accepted.Ride.ID,
		ActorID: passengerID,
		Reason:  domain.CancellationReasonPassengerChangedMind,
	}); err != nil {
		t.Fatalf("passenger cancel: %v", err)
	}
	assertDriverCredits(t, ctx, fixture, driverID, 100)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries
WHERE kind = 'booking_fee_refund' AND amount = 5 AND ride_id = $1`, accepted.Ride.ID, 1)
}

func TestPassengerNoShowReturnsTheBookingFeeWithoutPenalty(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 154
	const driverID = 254
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
	accepted, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
	if err != nil {
		t.Fatalf("accept offer: %v", err)
	}
	if _, err := fixture.pool.Exec(ctx, `
UPDATE rides
SET status = 'arrived',
    arrived_at = CURRENT_TIMESTAMP - interval '10 minutes',
    waiting_until = CURRENT_TIMESTAMP - interval '1 minute'
WHERE id = $1`, accepted.Ride.ID); err != nil {
		t.Fatalf("finish pickup wait: %v", err)
	}

	if _, err := fixture.store.MarkPassengerNoShow(ctx, accepted.Ride.ID, driverID); err != nil {
		t.Fatalf("mark no-show: %v", err)
	}
	assertDriverCredits(t, ctx, fixture, driverID, 100)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries WHERE kind = 'cancellation_penalty' AND ride_id = $1`, accepted.Ride.ID, 0)
}
