//go:build integration

package ride_test

import (
	"context"
	"errors"
	"testing"
	"time"

	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	pushpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/adapter/postgres"
	pushdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func (fixture *postgresRideFixture) setPassengerCount(
	t *testing.T, ctx context.Context, table string, id, count int,
) {
	t.Helper()
	if _, err := fixture.pool.Exec(ctx, "UPDATE "+table+" SET passenger_count = $2 WHERE id = $1", id, count); err != nil {
		t.Fatalf("set passenger count: %v", err)
	}
}

func (fixture *postgresRideFixture) seatGroup(
	t *testing.T, ctx context.Context, passengerID, driverID, count int,
) {
	t.Helper()
	fixture.seedPassenger(t, ctx, passengerID)
	rideID := fixture.createRide(t, ctx, passengerID, driverID, "in_transit", 5000)
	fixture.setPassengerCount(t, ctx, "rides", rideID, count)
}

func (fixture *postgresRideFixture) requestForGroup(
	t *testing.T, ctx context.Context, passengerID, count int,
) int {
	t.Helper()
	fixture.seedPassenger(t, ctx, passengerID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	fixture.setPassengerCount(t, ctx, "bid_sessions", sessionID, count)
	return sessionID
}

func TestDriverWithFourPeopleCannotTakeAGroupOfThree(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedDriver(t, ctx, 301)
	fixture.seatGroup(t, ctx, 401, 301, 4)
	groupID := fixture.requestForGroup(t, ctx, 101, 3)
	soloID := fixture.requestForGroup(t, ctx, 102, 1)
	fixture.seedPassenger(t, ctx, 103)

	chosen := targetedSession(103, 301)
	chosen.PassengerCount = 3
	if _, err := fixture.dispatchStore.CreateSession(ctx, chosen); !errors.Is(err, ridedomain.ErrDriverCapacityReached) {
		t.Fatalf("CreateSession() error = %v, want ErrDriverCapacityReached", err)
	}
	offer := dispatchdomain.BidOffer{SessionID: groupID, DriverID: 301, ProposedFareAmount: 6000}
	if _, err := fixture.dispatchStore.PlaceOffer(ctx, offer); !errors.Is(err, ridedomain.ErrDriverCapacityReached) {
		t.Fatalf("PlaceOffer() error = %v, want ErrDriverCapacityReached", err)
	}
	lateOfferID := fixture.createBidOffer(t, ctx, groupID, 301)
	if _, err := fixture.dispatchStore.AcceptOffer(ctx, groupID, lateOfferID, 101); !errors.Is(err, ridedomain.ErrDriverCapacityReached) {
		t.Fatalf("AcceptOffer() error = %v, want ErrDriverCapacityReached", err)
	}
	directRideID := fixture.createRide(t, ctx, 103, 0, "requested", 5000)
	fixture.setPassengerCount(t, ctx, "rides", directRideID, 3)
	if _, err := fixture.store.AcceptRide(ctx, directRideID, 301); !errors.Is(err, ridedomain.ErrDriverCapacityReached) {
		t.Fatalf("AcceptRide() error = %v, want ErrDriverCapacityReached", err)
	}

	listed, err := fixture.dispatchStore.ActiveSessions(ctx, new(301))
	if err != nil || len(listed) != 1 || listed[0].ID != soloID {
		t.Fatalf("ActiveSessions() = %+v, %v, want only the request for one person", listed, err)
	}
	online, err := fixture.dispatchStore.OnlineDrivers(ctx, []int{301})
	if err != nil || len(online) != 1 || online[0].OnboardPassengerCount != 4 {
		t.Fatalf("OnlineDrivers() = %+v, %v, want four people on board", online, err)
	}
	offer.SessionID = soloID
	if _, err := fixture.dispatchStore.PlaceOffer(ctx, offer); err != nil {
		t.Fatalf("PlaceOffer() for the last seat error = %v", err)
	}
}

func TestRideRequestAlertsReachDriversWithEnoughSeats(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedDriver(t, ctx, 301)
	fixture.seatGroup(t, ctx, 401, 301, 4)
	if _, err := fixture.pool.Exec(ctx, "INSERT INTO push_devices (token, user_id, platform) VALUES ('device-301', 301, 'android')"); err != nil {
		t.Fatal(err)
	}
	pushStore, err := pushpostgres.NewStore(fixture.pool)
	if err != nil {
		t.Fatal(err)
	}
	for count, want := range map[int]int{1: 1, 2: 0, 3: 0} {
		alerted, err := pushStore.PoolDriverIDs(ctx, pushdomain.PoolQuery{
			OnlineSince:    time.Now().Add(-time.Hour),
			PassengerCount: count,
			SeatLimit:      ridedomain.SeatsPerDriver,
			Limit:          10,
		})
		if err != nil || len(alerted) != want {
			t.Errorf("PoolDriverIDs() for %d people = %v, %v, want %d", count, alerted, err, want)
		}
	}
}

func TestTakingAGroupWithdrawsOffersThatNoLongerFit(t *testing.T) {
	accept := map[string]func(*postgresRideFixture, *testing.T, context.Context){
		"through an offer": func(fixture *postgresRideFixture, t *testing.T, ctx context.Context) {
			sessionID := fixture.requestForGroup(t, ctx, 101, 3)
			offerID := fixture.createBidOffer(t, ctx, sessionID, 301)
			accepted, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, 101)
			if err != nil {
				t.Fatalf("AcceptOffer() error = %v", err)
			}
			if len(accepted.WithdrawnOffers) != 1 || accepted.WithdrawnOffers[0].Session.PassengerID != 103 {
				t.Fatalf("withdrawn offers = %+v, want the group of three", accepted.WithdrawnOffers)
			}
		},
		"directly": func(fixture *postgresRideFixture, t *testing.T, ctx context.Context) {
			fixture.seedPassenger(t, ctx, 101)
			rideID := fixture.createRide(t, ctx, 101, 0, "requested", 5000)
			fixture.setPassengerCount(t, ctx, "rides", rideID, 3)
			if _, err := fixture.store.AcceptRide(ctx, rideID, 301); err != nil {
				t.Fatalf("AcceptRide() error = %v", err)
			}
		},
	}
	for name, take := range accept {
		t.Run(name, func(t *testing.T) {
			fixture := newPostgresRideFixture(t)
			ctx := t.Context()
			fixture.seedDriver(t, ctx, 301)
			fits := fixture.createBidOffer(t, ctx, fixture.requestForGroup(t, ctx, 102, 2), 301)
			tooMany := fixture.createBidOffer(t, ctx, fixture.requestForGroup(t, ctx, 103, 3), 301)

			take(fixture, t, ctx)

			assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE id = $1 AND status = 'pending'`, fits, 1)
			assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE id = $1 AND status = 'rejected'`, tooMany, 1)
		})
	}
}

func TestGroupsAcceptedTogetherNeverOverfillADriver(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	fixture.seedDriver(t, ctx, 301)
	start := make(chan struct{})
	results := make(chan error, 4)
	for index := range cap(results) {
		passengerID := 101 + index
		sessionID := fixture.requestForGroup(t, ctx, passengerID, 2)
		offerID := fixture.createBidOffer(t, ctx, sessionID, 301)
		go func() {
			<-start
			_, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
			results <- err
		}()
	}
	close(start)
	accepted := 0
	for range cap(results) {
		if err := <-results; err == nil {
			accepted++
		}
	}
	if accepted != 2 {
		t.Fatalf("accepted groups = %d, want 2", accepted)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT COALESCE(SUM(passenger_count), 0) FROM rides WHERE driver_id = $1`, 301, 4)
}
