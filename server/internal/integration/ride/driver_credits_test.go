//go:build integration

package ride_test

import (
	"context"
	"errors"
	"testing"
	"time"

	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	ridelifecycle "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
)

func TestOfferAcceptanceChargesTheDriverBookingFeeOnce(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 131
	const driverID = 231
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)

	accepted, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
	if err != nil {
		t.Fatalf("accept offer: %v", err)
	}
	if _, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID); err != nil {
		t.Fatalf("replay offer acceptance: %v", err)
	}

	assertDriverCredits(t, ctx, fixture, driverID, 100-creditdomain.BookingFee)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM driver_credit_entries
WHERE kind = 'booking_fee' AND amount = -5 AND balance_after = 95 AND ride_id = $1`, accepted.Ride.ID, 1)
}

func TestDriverWithoutCreditsCannotOfferOrBeAccepted(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 132
	const driverID = 232
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
	fixture.setDriverCredits(t, ctx, driverID, creditdomain.BookingFee-1)

	if _, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID); !errors.Is(err, dispatchdomain.ErrDriverUnavailable) {
		t.Fatalf("accept offer error = %v, want driver unavailable", err)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE passenger_id = $1`, passengerID, 0)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE id = $1 AND status = 'pending'`, offerID, 1)

	otherSessionPassenger := 133
	fixture.seedPassenger(t, ctx, otherSessionPassenger)
	otherSessionID := fixture.createBidSession(t, ctx, otherSessionPassenger)
	_, err := fixture.dispatchStore.PlaceOffer(ctx, dispatchdomain.BidOffer{
		SessionID:          otherSessionID,
		DriverID:           driverID,
		ProposedFareAmount: 2000,
	})
	if !errors.Is(err, creditdomain.ErrInsufficientCredits) {
		t.Fatalf("place offer error = %v, want insufficient credits", err)
	}
	assertDriverCredits(t, ctx, fixture, driverID, creditdomain.BookingFee-1)
}

func TestConcurrentAcceptancesNeverOverdrawCredits(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const driverID = 234
	fixture.seedDriver(t, ctx, driverID)
	fixture.setDriverCredits(t, ctx, driverID, creditdomain.BookingFee)
	fixture.seedPassenger(t, ctx, 134)
	fixture.seedPassenger(t, ctx, 135)
	rideID := fixture.createRide(t, ctx, 134, 0, "requested", 2000)
	sessionID := fixture.createBidSession(t, ctx, 135)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})

	start := make(chan struct{})
	results := make(chan error, 2)
	go func() { <-start; _, err := service.AcceptRide(ctx, rideID, driverID); results <- err }()
	go func() {
		<-start
		_, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, 135)
		results <- err
	}()
	close(start)
	first, second := <-results, <-results
	if (first == nil) == (second == nil) {
		t.Fatalf("acceptances returned (%v, %v), want exactly one success", first, second)
	}

	assertDriverCredits(t, ctx, fixture, driverID, 0)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM driver_credit_entries WHERE driver_id = $1`, driverID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM rides WHERE driver_id = $1 AND status = 'accepted'`, driverID, 1)
}

func assertDriverCredits(t *testing.T, ctx context.Context, fixture *postgresRideFixture, driverID int, want int64) {
	t.Helper()
	var balance int64
	if err := fixture.pool.QueryRow(ctx, `
SELECT balance FROM driver_credit_accounts WHERE driver_id = $1`, driverID).Scan(&balance); err != nil {
		t.Fatalf("read driver %d credits: %v", driverID, err)
	}
	if balance != want {
		t.Fatalf("driver %d credits = %d, want %d", driverID, balance, want)
	}
}
