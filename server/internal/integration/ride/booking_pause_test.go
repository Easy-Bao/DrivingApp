//go:build integration

package ride_test

import (
	"context"
	"errors"
	"testing"
	"time"

	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	ridelifecycle "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func TestRepeatedLateCancellationsPauseBooking(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 161
	const driverID = 261
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})

	cancelRide := func(acceptedAgo time.Duration, reason domain.CancellationReason) {
		t.Helper()
		rideID := fixture.createRide(t, ctx, passengerID, driverID, "accepted", 2000)
		if _, err := fixture.pool.Exec(ctx, `
UPDATE rides SET accepted_at = CURRENT_TIMESTAMP - make_interval(secs => $2) WHERE id = $1`,
			rideID, acceptedAgo.Seconds()); err != nil {
			t.Fatalf("set acceptance time: %v", err)
		}
		if _, err := service.Cancel(ctx, domain.CancellationRequest{
			RideID:  rideID,
			ActorID: passengerID,
			Reason:  reason,
		}); err != nil {
			t.Fatalf("passenger cancel: %v", err)
		}
	}
	createSession := func() error {
		_, err := fixture.dispatchStore.CreateSession(ctx, dispatchdomain.BidSession{
			PassengerID:       passengerID,
			PickupLatitude:    14.5,
			PickupLongitude:   121.0,
			PickupName:        "Origin",
			DropoffLatitude:   14.6,
			DropoffLongitude:  121.1,
			DropoffName:       "Destination",
			DistanceKm:        2,
			DurationMinutes:   10,
			OfferedFareAmount: 2000,
			ExpiresAt:         time.Now().Add(10 * time.Minute),
		})
		return err
	}

	cancelRide(30*time.Second, domain.CancellationReasonPassengerChangedMind)
	cancelRide(10*time.Minute, domain.CancellationReasonPassengerChangedMind)
	cancelRide(10*time.Minute, domain.CancellationReasonDriverTakingTooLong)
	if _, err := fixture.pool.Exec(ctx, `
UPDATE rides SET cancellation_responsibility = 'driver_fault'
WHERE passenger_id = $1 AND cancellation_reason = 'driver_taking_too_long'`, passengerID); err != nil {
		t.Fatalf("clear reviewed cancellation: %v", err)
	}
	if err := createSession(); err != nil {
		t.Fatalf("booking after free and cleared cancellations: %v", err)
	}
	if _, err := fixture.pool.Exec(ctx, `
UPDATE bid_sessions SET status = 'cancelled' WHERE passenger_id = $1`, passengerID); err != nil {
		t.Fatalf("close bid session: %v", err)
	}

	cancelRide(10*time.Minute, domain.CancellationReasonFoundAnotherRide)
	cancelRide(10*time.Minute, domain.CancellationReasonDriverNoShow)
	err := createSession()
	paused, ok := errors.AsType[domain.BookingPausedError](err)
	if !ok {
		t.Fatalf("booking after three late cancellations error = %v, want booking paused", err)
	}
	if wait := time.Until(paused.Until); wait < 29*time.Minute || wait > 31*time.Minute {
		t.Fatalf("pause lasts %s, want about 30 minutes", wait)
	}
	if _, err := fixture.store.CreateRide(ctx, domain.Ride{PassengerID: passengerID, FareAmount: 2000}); !errors.Is(err, domain.ErrBookingPaused) {
		t.Fatalf("direct ride error = %v, want booking paused", err)
	}
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM rides WHERE passenger_id = $1 AND status <> 'cancelled'`, passengerID, 0)
}
