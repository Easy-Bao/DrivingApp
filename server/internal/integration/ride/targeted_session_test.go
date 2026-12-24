//go:build integration

package ride_test

import (
	"errors"
	"strings"
	"testing"
	"time"

	dispatchapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	pushpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/adapter/postgres"
	pushdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func targetedSession(passengerID, targetID int) dispatchdomain.BidSession {
	return dispatchdomain.BidSession{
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
		Status:            "open",
		TargetDriverID:    &targetID,
		ExpiresAt:         time.Now().Add(10 * time.Minute),
	}
}

func TestRequestToOneDriverNeedsAnOnlineDriver(t *testing.T) {
	cases := map[string]func(fixture *postgresRideFixture, t *testing.T){
		"a passenger account": func(fixture *postgresRideFixture, t *testing.T) {
			fixture.seedPassenger(t, t.Context(), 301)
		},
		"an offline driver": func(fixture *postgresRideFixture, t *testing.T) {
			fixture.seedDriver(t, t.Context(), 301)
			if _, err := fixture.pool.Exec(t.Context(), "UPDATE driver_profiles SET is_online = false WHERE user_id = 301"); err != nil {
				t.Fatal(err)
			}
		},
		"a suspended driver": func(fixture *postgresRideFixture, t *testing.T) {
			fixture.seedDriver(t, t.Context(), 301)
			if _, err := fixture.pool.Exec(t.Context(), "UPDATE users SET account_status = 'suspended' WHERE id = 301"); err != nil {
				t.Fatal(err)
			}
		},
		"nobody": func(*postgresRideFixture, *testing.T) {},
	}
	for name, seedTarget := range cases {
		t.Run(name, func(t *testing.T) {
			fixture := newPostgresRideFixture(t)
			fixture.seedPassenger(t, t.Context(), 101)
			seedTarget(fixture, t)

			_, err := fixture.dispatchStore.CreateSession(t.Context(), targetedSession(101, 301))

			if !errors.Is(err, dispatchdomain.ErrDriverUnavailable) {
				t.Fatalf("CreateSession() error = %v, want ErrDriverUnavailable", err)
			}
		})
	}
}

func TestRequestToOneOnlineDriverIsCreated(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	fixture.seedPassenger(t, t.Context(), 101)
	fixture.seedDriver(t, t.Context(), 301)

	session, err := fixture.dispatchStore.CreateSession(t.Context(), targetedSession(101, 301))

	if err != nil {
		t.Fatalf("CreateSession() error = %v", err)
	}
	if session.TargetDriverID == nil || *session.TargetDriverID != 301 {
		t.Fatalf("target driver = %v, want 301", session.TargetDriverID)
	}
}

func TestPassengerCountFollowsTheRequestOntoTheTrip(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedPassenger(t, ctx, 101)
	fixture.seedDriver(t, ctx, 301)
	request := targetedSession(101, 301)
	request.PassengerCount = 3

	session, err := fixture.dispatchStore.CreateSession(ctx, request)
	if err != nil || session.PassengerCount != 3 {
		t.Fatalf("CreateSession() = %d people, %v, want 3", session.PassengerCount, err)
	}
	listed, err := fixture.dispatchStore.ActiveSessions(ctx, new(301))
	if err != nil || len(listed) != 1 || listed[0].PassengerCount != 3 {
		t.Fatalf("ActiveSessions() = %+v, %v, want one request for 3 people", listed, err)
	}
	offerID := fixture.createBidOffer(t, ctx, session.ID, 301)
	accepted, err := fixture.dispatchStore.AcceptOffer(ctx, session.ID, offerID, 101)
	if err != nil || accepted.Session.PassengerCount != 3 || accepted.Ride.PassengerCount != 3 {
		t.Fatalf("AcceptOffer() = %d and %d people, %v, want 3",
			accepted.Session.PassengerCount, accepted.Ride.PassengerCount, err)
	}
	ride, err := fixture.store.Get(ctx, accepted.Ride.ID)
	if err != nil || ride.PassengerCount != 3 {
		t.Fatalf("Get() = %d people, %v, want 3", ride.PassengerCount, err)
	}
}

func TestStoredPassengerCountIsLimited(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	fixture.seedPassenger(t, t.Context(), 101)
	id := fixture.createBidSession(t, t.Context(), 101)

	for _, count := range []int{0, 6} {
		_, err := fixture.pool.Exec(t.Context(),
			"UPDATE bid_sessions SET passenger_count = $2 WHERE id = $1", id, count)
		if err == nil || !strings.Contains(err.Error(), "bid_sessions_passenger_count_check") {
			t.Fatalf("passenger count %d error = %v, want the count check", count, err)
		}
	}
}

func TestDriverWithEveryRideTakenIsLeftOut(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedPassenger(t, ctx, 101)
	fixture.seedDriver(t, ctx, 301)
	if _, err := fixture.pool.Exec(ctx, "INSERT INTO push_devices (token, user_id, platform) VALUES ('device-301', 301, 'android')"); err != nil {
		t.Fatal(err)
	}
	pushStore, err := pushpostgres.NewStore(fixture.pool)
	if err != nil {
		t.Fatal(err)
	}
	assertListed := func(want int) {
		t.Helper()
		online, err := fixture.dispatchStore.OnlineDrivers(ctx, []int{301})
		if err != nil || len(online) != want {
			t.Fatalf("OnlineDrivers() = %v, %v, want %d", online, err, want)
		}
		alerted, err := pushStore.PoolDriverIDs(ctx, pushdomain.PoolQuery{
			OnlineSince:    time.Now().Add(-time.Hour),
			MaxActiveRides: ridedomain.MaxActiveRidesPerDriver,
			Limit:          10,
		})
		if err != nil || len(alerted) != want {
			t.Fatalf("PoolDriverIDs() = %v, %v, want %d", alerted, err, want)
		}
	}

	for index := range ridedomain.MaxActiveRidesPerDriver {
		assertListed(1)
		passengerID := 401 + index
		fixture.seedPassenger(t, ctx, passengerID)
		fixture.createRide(t, ctx, passengerID, 301, "accepted", 5000)
	}
	assertListed(0)

	_, err = fixture.dispatchStore.CreateSession(ctx, targetedSession(101, 301))
	if !errors.Is(err, dispatchdomain.ErrDriverUnavailable) {
		t.Fatalf("CreateSession() error = %v, want ErrDriverUnavailable", err)
	}
}

func TestStoredRequestTextIsLimited(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	fixture.seedPassenger(t, t.Context(), 101)
	id := fixture.createBidSession(t, t.Context(), 101)

	_, err := fixture.pool.Exec(t.Context(),
		"UPDATE bid_sessions SET passenger_note = $2 WHERE id = $1", id, strings.Repeat("n", 501))

	if err == nil || !strings.Contains(err.Error(), "bid_sessions_text_lengths_check") {
		t.Fatalf("over-long note error = %v, want the length check", err)
	}
}

func TestRequestedDriverAcceptingStartsTheTrip(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	fixture.seedPassenger(t, t.Context(), 101)
	fixture.seedDriver(t, t.Context(), 301)
	session, err := fixture.dispatchStore.CreateSession(t.Context(), targetedSession(101, 301))
	if err != nil {
		t.Fatal(err)
	}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: fixture.dispatchStore})

	offer, err := service.PlaceOffer(t.Context(), dispatchdomain.BidOffer{
		SessionID: session.ID, DriverID: 301, ProposedFareAmount: session.OfferedFareAmount,
	})
	if err != nil || offer.Status != "accepted" {
		t.Fatalf("PlaceOffer() = %+v, %v; want an accepted offer", offer, err)
	}
	assertRowCount(t, t.Context(), fixture.pool, `
SELECT count(*) FROM rides WHERE passenger_id = 101 AND driver_id = $1 AND status = 'accepted'`, 301, 1)

	_, _, ride, err := service.AcceptOffer(t.Context(), session.ID, int(offer.ID), 101)
	if err != nil || ride.PassengerID != 101 {
		t.Fatalf("AcceptOffer() after the match = %+v, %v; want the same trip", ride, err)
	}
	assertRowCount(t, t.Context(), fixture.pool, `SELECT count(*) FROM rides WHERE passenger_id = $1`, 101, 1)
}
