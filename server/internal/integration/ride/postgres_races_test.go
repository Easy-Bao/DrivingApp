//go:build integration

package ride_test

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	dispatchpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/adapter/postgres"
	dispatchapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	reviewpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/adapter/postgres"
	reviewdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/domain"
	ridepostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/adapter/postgres"
	ridelifecycle "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
)

type expiryEventRecorder struct {
	events []event.RealtimeEvent
}

func (recorder *expiryEventRecorder) Publish(_ context.Context, update event.RealtimeEvent) error {
	recorder.events = append(recorder.events, update)
	return nil
}

func TestBidExpiryNotifiesThePassengerAndAffectedDriversOnce(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 5*time.Second)
	defer cancel()
	const passengerID = 101
	const targetDriverID = 201
	const otherDriverID = 202
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, targetDriverID)
	fixture.seedDriver(t, ctx, otherDriverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	fixture.createBidOffer(t, ctx, sessionID, targetDriverID)
	fixture.createBidOffer(t, ctx, sessionID, otherDriverID)
	if _, err := fixture.pool.Exec(ctx, `UPDATE bid_sessions SET target_driver_id = $2 WHERE id = $1`, sessionID, targetDriverID); err != nil {
		t.Fatal(err)
	}
	recorder := &expiryEventRecorder{}
	service := dispatchapp.NewService(dispatchapp.Dependencies{
		ExpireSessions: fixture.dispatchStore.ExpireAllElapsedBidSessions,
		EventPublisher: recorder,
		Now:            func() time.Time { return time.Now().Add(time.Hour) },
	})
	if count, err := service.ExpireElapsedSessions(ctx); err != nil || count != 1 {
		t.Fatalf("expire sessions = (%d, %v), want (1, nil)", count, err)
	}
	if count, err := service.ExpireElapsedSessions(ctx); err != nil || count != 0 {
		t.Fatalf("replayed expiry = (%d, %v), want (0, nil)", count, err)
	}
	if len(recorder.events) != 2 {
		t.Fatalf("expiry events = %v, want two scoped updates", recorder.events)
	}
	wantScopes := []event.Scope{{PassengerID: "101", DriverID: "201"}, {DriverID: "202"}}
	for index, update := range recorder.events {
		if update.Type != event.RideOfferUpdated || update.Scope != wantScopes[index] {
			t.Fatalf("expiry event = %+v, want ride offer update for %+v", update, wantScopes[index])
		}
		payload, ok := update.Payload["session"].(map[string]any)
		if !ok || payload["id"] != sessionID || payload["status"] != "expired" {
			t.Fatalf("expiry payload = %v", update.Payload)
		}
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_sessions WHERE id = $1 AND status = 'expired'`, sessionID, 1)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE session_id = $1 AND status = 'rejected'`, sessionID, 2)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM notifications WHERE user_id = $1`, passengerID, 1)
}

func TestConcurrentOfferAcceptanceCreatesOneRideAndSettlement(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 101
	const firstDriverID = 201
	const secondDriverID = 202
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, firstDriverID)
	fixture.seedDriver(t, ctx, secondDriverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	firstOfferID := fixture.createBidOffer(t, ctx, sessionID, firstDriverID)
	secondOfferID := fixture.createBidOffer(t, ctx, sessionID, secondDriverID)

	start := make(chan struct{})
	results := make(chan error, 2)
	for _, offerID := range []int{firstOfferID, secondOfferID} {
		go func(offerID int) {
			<-start
			_, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
			results <- err
		}(offerID)
	}
	close(start)
	firstErr := <-results
	secondErr := <-results
	if (firstErr == nil) == (secondErr == nil) {
		t.Fatalf("offer acceptances returned (%v, %v), want exactly one success", firstErr, secondErr)
	}

	var sessionStatus string
	var acceptedDriverID pgtype.Int4
	if err := fixture.pool.QueryRow(ctx, `
SELECT status, accepted_driver_id
FROM bid_sessions
WHERE id = $1`, sessionID).Scan(&sessionStatus, &acceptedDriverID); err != nil {
		t.Fatalf("read accepted session: %v", err)
	}
	if sessionStatus != "accepted" || !acceptedDriverID.Valid {
		t.Fatalf("session state = (%q, %v), want accepted session with a driver", sessionStatus, acceptedDriverID)
	}
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM bid_offers
WHERE session_id = $1 AND status = 'accepted'`, sessionID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM bid_offers
WHERE session_id = $1 AND status = 'rejected'`, sessionID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM rides WHERE passenger_id = $1`, passengerID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM ride_settlements AS settlement
JOIN rides ON rides.id = settlement.ride_id
WHERE rides.passenger_id = $1`, passengerID, 1)
}

func TestConcurrentBookingReferenceAllocation(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	results := make(chan string, 32)
	failures := make(chan error, 32)
	var workers sync.WaitGroup
	for range 32 {
		workers.Go(func() {
			var reference string
			err := fixture.pool.QueryRow(t.Context(), "SELECT allocate_booking_reference()").Scan(&reference)
			if err != nil {
				failures <- err
				return
			}
			results <- reference
		})
	}
	workers.Wait()
	close(results)
	close(failures)
	for err := range failures {
		t.Fatalf("allocate concurrent reference: %v", err)
	}
	unique := make(map[string]bool)
	for reference := range results {
		if unique[reference] {
			t.Fatalf("duplicate reference: %q", reference)
		}
		unique[reference] = true
	}
	if len(unique) != 32 {
		t.Fatalf("allocated %d references, want 32", len(unique))
	}
}

func TestBookingReferenceSurvivesOfferAcceptance(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedPassenger(t, ctx, 501)
	fixture.seedDriver(t, ctx, 601)
	sessionID := fixture.createBidSession(t, ctx, 501)
	offerID := fixture.createBidOffer(t, ctx, sessionID, 601)
	session, err := fixture.dispatchStore.Session(ctx, sessionID)
	if err != nil {
		t.Fatal(err)
	}
	accepted, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, 501)
	if err != nil {
		t.Fatal(err)
	}
	if len(session.BookingReference) != 15 || session.BookingReference[:4] != "7016" ||
		accepted.Session.BookingReference != session.BookingReference || accepted.Ride.BookingReference != session.BookingReference {
		t.Fatalf("reference changed across acceptance: %q %q %q", session.BookingReference, accepted.Session.BookingReference, accepted.Ride.BookingReference)
	}
}

func TestConcurrentOfferAcceptanceStopsAtFiveActiveBookings(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	const driverID = 207
	fixture.seedDriver(t, ctx, driverID)
	type attempt struct{ sessionID, offerID, passengerID int }
	attempts := make([]attempt, 0, 6)
	for i := range 6 {
		passengerID := 105 + i
		fixture.seedPassenger(t, ctx, passengerID)
		sessionID := fixture.createBidSession(t, ctx, passengerID)
		offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
		attempts = append(attempts, attempt{sessionID, offerID, passengerID})
	}
	start := make(chan struct{})
	results := make(chan error, len(attempts))
	for _, a := range attempts {
		go func() {
			<-start
			_, err := fixture.dispatchStore.AcceptOffer(ctx, a.sessionID, a.offerID, a.passengerID)
			results <- err
		}()
	}
	close(start)
	successes := 0
	for range attempts {
		if err := <-results; err == nil {
			successes++
		}
	}
	if successes != 5 {
		t.Fatalf("successful acceptances = %d, want 5", successes)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE driver_id = $1 AND status IN ('assigned', 'accepted', 'arrived', 'in_transit')`, driverID, 5)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE driver_id = $1 AND status = 'accepted'`, driverID, 5)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM ride_settlements AS settlement JOIN rides ON rides.id = settlement.ride_id WHERE rides.driver_id = $1`, driverID, 5)
}

func TestCrossSessionAcceptancesAtCapacityDoNotDeadlock(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 60*time.Second)
	defer cancel()
	nextUserID := 1000
	newUser := func(seed func(*testing.T, context.Context, int)) int {
		nextUserID++
		seed(t, ctx, nextUserID)
		return nextUserID
	}
	for iteration := range 20 {
		firstDriver := newUser(fixture.seedDriver)
		secondDriver := newUser(fixture.seedDriver)
		for range domain.MaxActiveRidesPerDriver - 1 {
			fixture.createRide(t, ctx, newUser(fixture.seedPassenger), firstDriver, "accepted", 2000)
			fixture.createRide(t, ctx, newUser(fixture.seedPassenger), secondDriver, "accepted", 2000)
		}
		firstPassenger := newUser(fixture.seedPassenger)
		secondPassenger := newUser(fixture.seedPassenger)
		firstSession := fixture.createBidSession(t, ctx, firstPassenger)
		secondSession := fixture.createBidSession(t, ctx, secondPassenger)
		firstAccepted := fixture.createBidOffer(t, ctx, firstSession, firstDriver)
		fixture.createBidOffer(t, ctx, firstSession, secondDriver)
		secondAccepted := fixture.createBidOffer(t, ctx, secondSession, secondDriver)
		fixture.createBidOffer(t, ctx, secondSession, firstDriver)

		start := make(chan struct{})
		results := make(chan error, 2)
		accept := func(sessionID, offerID, passengerID int) {
			<-start
			_, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
			results <- err
		}
		go accept(firstSession, firstAccepted, firstPassenger)
		go accept(secondSession, secondAccepted, secondPassenger)
		close(start)
		for range 2 {
			if err := <-results; err != nil {
				t.Fatalf("iteration %d: cross-session acceptance failed: %v", iteration, err)
			}
		}
		for _, sessionID := range []int{firstSession, secondSession} {
			assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE session_id = $1 AND status = 'pending'`, sessionID, 0)
		}
	}
}

func TestConcurrentDirectAndBidAcceptanceShareDriverCapacity(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	const driverID = 207
	fixture.seedDriver(t, ctx, driverID)
	for i, status := range []string{"assigned", "accepted", "arrived", "in_transit"} {
		passengerID := 105 + i
		fixture.seedPassenger(t, ctx, passengerID)
		fixture.createRide(t, ctx, passengerID, driverID, status, 2000)
	}
	fixture.seedPassenger(t, ctx, 109)
	fixture.seedPassenger(t, ctx, 110)
	rideID := fixture.createRide(t, ctx, 109, 0, "requested", 2000)
	sessionID := fixture.createBidSession(t, ctx, 110)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})
	start := make(chan struct{})
	directResult := make(chan error, 1)
	bidResult := make(chan error, 1)
	go func() { <-start; _, err := service.AcceptRide(ctx, rideID, driverID); directResult <- err }()
	go func() {
		<-start
		_, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, 110)
		bidResult <- err
	}()
	close(start)
	directErr, bidErr := <-directResult, <-bidResult
	if (directErr == nil) == (bidErr == nil) {
		t.Fatalf("direct acceptance = %v, bid acceptance = %v, want exactly one success", directErr, bidErr)
	}
	if directErr == nil {
		if !errors.Is(bidErr, dispatchdomain.ErrOfferNotFound) {
			t.Fatalf("bid acceptance = %v, want the withdrawn offer to be unavailable", bidErr)
		}
		assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE id = $1 AND status = 'rejected'`, offerID, 1)
	} else {
		if !errors.Is(directErr, domain.ErrDriverCapacityReached) {
			t.Fatalf("direct acceptance = %v, want capacity error", directErr)
		}
		assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE id = $1 AND status = 'accepted'`, offerID, 1)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE driver_id = $1 AND status IN ('assigned', 'accepted', 'arrived', 'in_transit')`, driverID, 5)
}

type simultaneousRideAcceptanceStore struct {
	*ridepostgres.RideRepository
	reads atomic.Int32
	ready chan struct{}
}

func (store *simultaneousRideAcceptanceStore) Get(ctx context.Context, rideID int) (domain.Ride, error) {
	ride, err := store.RideRepository.Get(ctx, rideID)
	if err != nil {
		return ride, err
	}
	reads := store.reads.Add(1)
	if reads == 2 {
		close(store.ready)
	}
	if reads <= 2 {
		select {
		case <-store.ready:
		case <-ctx.Done():
			return domain.Ride{}, ctx.Err()
		}
	}
	return ride, nil
}

func TestConcurrentDirectAcceptanceReplaysAtCapacityAndClearsPendingOffers(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	const driverID = 207
	fixture.seedDriver(t, ctx, driverID)
	for index, status := range []string{"assigned", "accepted", "arrived", "in_transit"} {
		passengerID := 105 + index
		fixture.seedPassenger(t, ctx, passengerID)
		fixture.createRide(t, ctx, passengerID, driverID, status, 2000)
	}
	fixture.seedPassenger(t, ctx, 109)
	fixture.seedPassenger(t, ctx, 110)
	rideID := fixture.createRide(t, ctx, 109, 0, "requested", 2000)
	sessionID := fixture.createBidSession(t, ctx, 110)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)
	store := &simultaneousRideAcceptanceStore{RideRepository: fixture.store, ready: make(chan struct{})}
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: store})
	results := make(chan error, 2)
	for range 2 {
		go func() {
			accepted, err := service.AcceptRide(ctx, rideID, driverID)
			if err == nil && accepted.ID != rideID {
				err = fmt.Errorf("accepted ride = %d, want %d", accepted.ID, rideID)
			}
			results <- err
		}()
	}
	first, second := <-results, <-results
	if first != nil || second != nil {
		t.Fatalf("same-driver acceptances = (%v, %v), want both successful", first, second)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM ride_settlements WHERE ride_id = $1`, rideID, 1)
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM bid_offers WHERE id = $1 AND status = 'rejected'`, offerID, 1)
}

func TestSessionCancellationRacingOfferAcceptanceHasOneCommittedOutcome(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 102
	const driverID = 203
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	sessionID := fixture.createBidSession(t, ctx, passengerID)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)

	start := make(chan struct{})
	type commandResult struct {
		name string
		err  error
	}
	results := make(chan commandResult, 2)
	go func() {
		<-start
		_, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
		results <- commandResult{name: "accept", err: err}
	}()
	go func() {
		<-start
		_, err := fixture.dispatchStore.CancelSession(ctx, sessionID, passengerID)
		results <- commandResult{name: "cancel", err: err}
	}()
	close(start)

	var acceptanceErr, cancellationErr error
	for range 2 {
		result := <-results
		if result.name == "accept" {
			acceptanceErr = result.err
		} else {
			cancellationErr = result.err
		}
	}
	if (acceptanceErr == nil) == (cancellationErr == nil) {
		t.Fatalf("acceptance and cancellation returned (%v, %v), want exactly one success", acceptanceErr, cancellationErr)
	}

	var status string
	if err := fixture.pool.QueryRow(ctx, `SELECT status FROM bid_sessions WHERE id = $1`, sessionID).Scan(&status); err != nil {
		t.Fatalf("read session status: %v", err)
	}
	switch status {
	case "accepted":
		if acceptanceErr != nil || cancellationErr == nil {
			t.Fatalf("accepted state has inconsistent command results: acceptance=%v cancellation=%v", acceptanceErr, cancellationErr)
		}
		assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE passenger_id = $1`, passengerID, 1)
		assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM ride_settlements AS settlement
JOIN rides ON rides.id = settlement.ride_id
WHERE rides.passenger_id = $1`, passengerID, 1)
	case "cancelled":
		if cancellationErr != nil || acceptanceErr == nil {
			t.Fatalf("cancelled state has inconsistent command results: acceptance=%v cancellation=%v", acceptanceErr, cancellationErr)
		}
		assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE passenger_id = $1`, passengerID, 0)
		assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM ride_settlements AS settlement
JOIN rides ON rides.id = settlement.ride_id
WHERE rides.passenger_id = $1`, passengerID, 0)
	default:
		t.Fatalf("session status = %q, want accepted or cancelled", status)
	}
}

func TestRideCancellationRacingWithAcceptancePreservesAtomicState(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 108
	const driverID = 210
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	rideID := fixture.createRide(t, ctx, passengerID, 0, "requested", 2000)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})

	start := make(chan struct{})
	type commandResult struct {
		name string
		err  error
	}
	results := make(chan commandResult, 2)
	go func() {
		<-start
		_, err := service.AcceptRide(ctx, rideID, driverID)
		results <- commandResult{name: "accept", err: err}
	}()
	go func() {
		<-start
		_, err := service.Cancel(ctx, domain.CancellationRequest{
			RideID:  rideID,
			ActorID: passengerID,
			Reason:  domain.CancellationReasonPassengerChangedMind,
		})
		results <- commandResult{name: "cancel", err: err}
	}()
	close(start)

	var acceptErr, cancelErr error
	for range 2 {
		result := <-results
		if result.name == "accept" {
			acceptErr = result.err
		} else {
			cancelErr = result.err
		}
	}

	var status string
	var assignedDriverID pgtype.Int4
	if err := fixture.pool.QueryRow(ctx, `
SELECT status, driver_id
FROM rides
WHERE id = $1`, rideID).Scan(&status, &assignedDriverID); err != nil {
		t.Fatalf("read ride state: %v", err)
	}
	var wantSettlements int
	switch status {
	case "accepted":
		if acceptErr != nil || !errors.Is(cancelErr, domain.ErrInvalidStatusTransition) {
			t.Fatalf("accepted state has inconsistent outcomes: acceptance=%v cancellation=%v", acceptErr, cancelErr)
		}
		if !assignedDriverID.Valid || assignedDriverID.Int32 != driverID {
			t.Fatalf("assigned driver = %v, want %d", assignedDriverID, driverID)
		}
		wantSettlements = 1
	case "cancelled":
		if cancelErr != nil {
			t.Fatalf("cancellation failed with cancelled state: %v", cancelErr)
		}
		if assignedDriverID.Valid {
			if assignedDriverID.Int32 != driverID || acceptErr != nil {
				t.Fatalf("cancelled accepted ride has inconsistent outcomes: driver=%v acceptance=%v", assignedDriverID, acceptErr)
			}
			wantSettlements = 1
		} else if !errors.Is(acceptErr, domain.ErrInvalidStatusTransition) {
			t.Fatalf("unassigned cancelled ride has inconsistent acceptance result: %v", acceptErr)
		}
	default:
		t.Fatalf("ride status = %q, want accepted or cancelled", status)
	}
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM ride_settlements WHERE ride_id = $1`, rideID, wantSettlements)
	wantCancellationRecords := 0
	if status == "cancelled" {
		wantCancellationRecords = 1
	}
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM ride_events WHERE ride_id = $1 AND to_status = 'cancelled'`, rideID, wantCancellationRecords)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM audit_events WHERE action = 'ride.cancelled' AND target_id = $1`, fmt.Sprint(rideID), wantCancellationRecords)
}

func TestStaleRideStateTransitionCannotOverwriteCancellation(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 109
	fixture.seedPassenger(t, ctx, passengerID)
	rideID := fixture.createRide(t, ctx, passengerID, 0, "requested", 2000)
	service := ridelifecycle.NewLifecycleService(ridelifecycle.LifecycleDependencies{Store: fixture.store})
	if _, err := service.Cancel(ctx, domain.CancellationRequest{
		RideID:  rideID,
		ActorID: passengerID,
		Reason:  domain.CancellationReasonPassengerChangedMind,
	}); err != nil {
		t.Fatalf("cancel requested ride: %v", err)
	}

	_, err := fixture.store.UpdateStatus(
		ctx,
		rideID,
		passengerID,
		string(domain.RideRequested),
		string(domain.RideAccepted),
		domain.RideTransition{EventType: domain.RideEventStatusChanged},
	)
	if !errors.Is(err, domain.ErrInvalidStatusTransition) {
		t.Fatalf("stale transition error = %v, want invalid ride status transition", err)
	}

	var status string
	if err := fixture.pool.QueryRow(ctx, `SELECT status FROM rides WHERE id = $1`, rideID).Scan(&status); err != nil {
		t.Fatalf("read ride after stale transition: %v", err)
	}
	if status != "cancelled" {
		t.Fatalf("ride status = %q, want cancelled", status)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM ride_events WHERE ride_id = $1`, rideID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM audit_events WHERE action = 'ride.cancelled' AND target_id = $1`, fmt.Sprint(rideID), 1)
}

func TestConcurrentRideCompletionWritesOneLifecycleEvent(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 103
	const driverID = 204
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	rideID := fixture.createRide(t, ctx, passengerID, driverID, "in_transit", 2000)

	start := make(chan struct{})
	results := make(chan error, 2)
	var workers sync.WaitGroup
	for range 2 {
		workers.Go(func() {
			<-start
			_, err := fixture.store.CompleteTrip(ctx, rideID, driverID)
			results <- err
		})
	}
	close(start)
	workers.Wait()
	firstErr := <-results
	secondErr := <-results
	if (firstErr == nil) == (secondErr == nil) {
		t.Fatalf("ride completions returned (%v, %v), want exactly one success", firstErr, secondErr)
	}

	var status string
	if err := fixture.pool.QueryRow(ctx, `SELECT status FROM rides WHERE id = $1`, rideID).Scan(&status); err != nil {
		t.Fatalf("read completed ride: %v", err)
	}
	if status != "completed" {
		t.Fatalf("ride status = %q, want completed", status)
	}
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM ride_events WHERE ride_id = $1 AND to_status = 'completed'`, rideID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*)
FROM audit_events
WHERE action = 'ride.completed' AND target_id = $1`, fmt.Sprint(rideID), 1)
}

func TestConcurrentCashSettlementCreditsWalletOnce(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 104
	const driverID = 205
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)
	rideID := fixture.createRide(t, ctx, passengerID, driverID, "completed", 2000)
	if _, err := fixture.pool.Exec(ctx, `
INSERT INTO ride_settlements (
    ride_id, gross_fare, commission_bps, commission_amount, driver_payout_amount
)
VALUES ($1, 2000, 1500, 300, 1700)`, rideID); err != nil {
		t.Fatalf("create ride settlement: %v", err)
	}
	request := domain.CashSettlementRequest{
		RideID:         rideID,
		DriverID:       driverID,
		ReceivedAmount: 2000,
		Outcome:        domain.CashOutcomePaid,
	}

	start := make(chan struct{})
	results := make(chan error, 2)
	var workers sync.WaitGroup
	for range 2 {
		workers.Go(func() {
			<-start
			_, err := fixture.store.SettleCash(ctx, request)
			results <- err
		})
	}
	close(start)
	workers.Wait()
	firstErr := <-results
	secondErr := <-results
	if firstErr != nil || secondErr != nil {
		t.Fatalf("cash settlement retries returned (%v, %v), want both successful", firstErr, secondErr)
	}

	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM wallet_ledgers WHERE ride_id = $1 AND kind = 'cash_trip'`, rideID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM audit_events WHERE action = 'ride.cash_settled' AND target_id = $1`, fmt.Sprint(rideID), 1)
	var balance int64
	if err := fixture.pool.QueryRow(ctx, `
SELECT balance FROM driver_wallet_accounts WHERE driver_id = $1`, driverID).Scan(&balance); err != nil {
		t.Fatalf("read driver wallet balance: %v", err)
	}
	if balance != 1700 {
		t.Fatalf("driver wallet balance = %d, want 1700", balance)
	}
	var paymentStatus, cashOutcome string
	if err := fixture.pool.QueryRow(ctx, `
SELECT payment_status, cash_outcome
FROM ride_settlements
WHERE ride_id = $1`, rideID).Scan(&paymentStatus, &cashOutcome); err != nil {
		t.Fatalf("read settled outcome: %v", err)
	}
	if paymentStatus != "paid" || cashOutcome != string(domain.CashOutcomePaid) {
		t.Fatalf("settlement state = (%q, %q), want paid", paymentStatus, cashOutcome)
	}
}

type postgresRideFixture struct {
	pool          *pgxpool.Pool
	store         *ridepostgres.RideRepository
	dispatchStore *dispatchpostgres.Store
}

func newPostgresRideFixture(t *testing.T) *postgresRideFixture {
	t.Helper()
	databaseURL := os.Getenv("TEST_DATABASE_URL")
	if databaseURL == "" {
		t.Skip("TEST_DATABASE_URL is not set")
	}

	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	admin, err := pgx.Connect(ctx, databaseURL)
	if err != nil {
		t.Fatalf("connect to test PostgreSQL database: %v", err)
	}
	schemaName := fmt.Sprintf("ride_race_it_%d", time.Now().UnixNano())
	quotedSchema := pgx.Identifier{schemaName}.Sanitize()
	if _, err := admin.Exec(ctx, "CREATE SCHEMA "+quotedSchema); err != nil {
		_ = admin.Close(context.Background())
		t.Fatalf("create isolated test schema: %v", err)
	}

	var pool *pgxpool.Pool
	t.Cleanup(func() {
		if pool != nil {
			pool.Close()
		}
		cleanupContext, cleanupCancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cleanupCancel()
		_, _ = admin.Exec(cleanupContext, "DROP SCHEMA "+quotedSchema+" CASCADE")
		_ = admin.Close(cleanupContext)
	})

	if _, err := admin.Exec(ctx, "SET search_path TO "+quotedSchema); err != nil {
		t.Fatalf("set isolated schema search path: %v", err)
	}
	for _, filename := range []string{
		"users.sql",
		"profiles.sql",
		"booking_references.sql",
		"bid_sessions.sql",
		"rides.sql",
		"credit_top_ups.sql",
		"driver_credits.sql",
		"reviews.sql",
		"bid_offers.sql",
		"notifications.sql",
		"ride_settlements.sql",
		"ride_events.sql",
		"ride_reports.sql",
		"lost_item_reports.sql",
		"driver_wallet_accounts.sql",
		"wallet_ledgers.sql",
		"audit_events.sql",
		"push_devices.sql",
	} {
		schema, err := os.ReadFile(filepath.Join("../../../db/schema", filename))
		if err != nil {
			t.Fatalf("read canonical schema %s: %v", filename, err)
		}
		if _, err := admin.Exec(ctx, string(schema)); err != nil {
			t.Fatalf("apply canonical schema %s: %v", filename, err)
		}
	}

	poolConfig, err := pgxpool.ParseConfig(databaseURL)
	if err != nil {
		t.Fatalf("parse test PostgreSQL connection: %v", err)
	}
	poolConfig.ConnConfig.RuntimeParams["search_path"] = quotedSchema
	poolConfig.MaxConns = 8
	pool, err = pgxpool.NewWithConfig(ctx, poolConfig)
	if err != nil {
		t.Fatalf("connect to isolated ride schema: %v", err)
	}
	if err := pool.Ping(ctx); err != nil {
		t.Fatalf("ping isolated ride schema: %v", err)
	}
	store, err := ridepostgres.NewRideRepository(ridepostgres.RideRepositoryConfig{
		Pool:                  pool,
		PlatformCommissionBPS: 1500,
		OnlinePresenceMaxAge:  time.Minute,
	})
	if err != nil {
		t.Fatalf("create ride persistence adapter: %v", err)
	}
	dispatchStore, err := dispatchpostgres.NewStore(dispatchpostgres.StoreConfig{
		Pool:                  pool,
		PlatformCommissionBPS: 1500,
		OnlinePresenceMaxAge:  time.Minute,
	})
	if err != nil {
		t.Fatalf("create dispatch persistence adapter: %v", err)
	}
	return &postgresRideFixture{pool: pool, store: store, dispatchStore: dispatchStore}
}

func (fixture *postgresRideFixture) seedPassenger(t *testing.T, ctx context.Context, userID int) {
	t.Helper()
	fixture.seedUser(t, ctx, userID, "passenger")
}

func (fixture *postgresRideFixture) seedDriver(t *testing.T, ctx context.Context, userID int) {
	t.Helper()
	fixture.seedUser(t, ctx, userID, "driver")
	if _, err := fixture.pool.Exec(ctx, `
INSERT INTO driver_profiles (
    user_id, name, vehicle_type, plate_number, rating, is_online, online_last_seen_at
)
VALUES ($1, $2, 'motorcycle', $3, 4.8, true, CURRENT_TIMESTAMP)`,
		userID,
		fmt.Sprintf("Driver %d", userID),
		fmt.Sprintf("PLATE-%d", userID),
	); err != nil {
		t.Fatalf("seed driver profile %d: %v", userID, err)
	}
	fixture.setDriverCredits(t, ctx, userID, 100)
}

func (fixture *postgresRideFixture) setDriverCredits(t *testing.T, ctx context.Context, driverID int, balance int64) {
	t.Helper()
	if _, err := fixture.pool.Exec(ctx, `
INSERT INTO driver_credit_accounts (driver_id, balance)
VALUES ($1, $2)
ON CONFLICT (driver_id) DO UPDATE SET balance = EXCLUDED.balance`, driverID, balance); err != nil {
		t.Fatalf("set driver %d credits: %v", driverID, err)
	}
}

func (fixture *postgresRideFixture) seedUser(t *testing.T, ctx context.Context, userID int, role string) {
	t.Helper()
	if _, err := fixture.pool.Exec(ctx, `
INSERT INTO users (id, name, phone, email, password_hash, role, is_verified)
VALUES ($1, $2, $3, $4, 'test-hash', $5, true)`,
		userID,
		fmt.Sprintf("User %d", userID),
		fmt.Sprintf("phone-%d", userID),
		fmt.Sprintf("user-%d@example.test", userID),
		role,
	); err != nil {
		t.Fatalf("seed user %d: %v", userID, err)
	}
}

func (fixture *postgresRideFixture) createBidSession(t *testing.T, ctx context.Context, passengerID int) int {
	t.Helper()
	var sessionID int
	if err := fixture.pool.QueryRow(ctx, `
INSERT INTO bid_sessions (
    passenger_id, ride_type, pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name, distance_km,
    duration_minutes, offered_fare, expires_at
)
VALUES ($1, 'Solo Ride', 14.5, 121.0, 'Origin', 14.6, 121.1, 'Destination',
    2.0, 10.0, 2000, CURRENT_TIMESTAMP + interval '10 minutes')
RETURNING id`, passengerID).Scan(&sessionID); err != nil {
		t.Fatalf("create bid session: %v", err)
	}
	return sessionID
}

func (fixture *postgresRideFixture) createBidOffer(
	t *testing.T,
	ctx context.Context,
	sessionID, driverID int,
) int {
	t.Helper()
	var offerID int
	if err := fixture.pool.QueryRow(ctx, `
INSERT INTO bid_offers (session_id, driver_id, driver_name, plate_number, vehicle_type, proposed_fare)
VALUES ($1, $2, $3, $4, 'motorcycle', 2000)
RETURNING id`,
		sessionID,
		driverID,
		fmt.Sprintf("Driver %d", driverID),
		fmt.Sprintf("PLATE-%d", driverID),
	).Scan(&offerID); err != nil {
		t.Fatalf("create bid offer: %v", err)
	}
	return offerID
}

func (fixture *postgresRideFixture) createRide(
	t *testing.T,
	ctx context.Context,
	passengerID, driverID int,
	status string,
	fare int64,
) int {
	t.Helper()
	dbDriverID := pgtype.Int4{}
	if driverID > 0 {
		dbDriverID = pgtype.Int4{Int32: int32(driverID), Valid: true}
	}
	var rideID int
	if err := fixture.pool.QueryRow(ctx, `
INSERT INTO rides (
    passenger_id, driver_id, status, fare_amount, ride_type,
    pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name,
    distance_km, duration_minutes, driver_name, vehicle_type, plate_number
)
VALUES ($1, $2, $3, $4, 'Solo Ride', 14.5, 121.0, 'Origin',
    14.6, 121.1, 'Destination', 2.0, 10.0, $5, 'motorcycle', $6)
RETURNING id`,
		passengerID,
		dbDriverID,
		status,
		fare,
		fmt.Sprintf("Driver %d", driverID),
		fmt.Sprintf("PLATE-%d", driverID),
	).Scan(&rideID); err != nil {
		t.Fatalf("create ride: %v", err)
	}
	return rideID
}

func assertRowCount(
	t *testing.T,
	ctx context.Context,
	pool *pgxpool.Pool,
	query string,
	argument any,
	want int,
) {
	t.Helper()
	var count int
	if err := pool.QueryRow(ctx, query, argument).Scan(&count); err != nil {
		t.Fatalf("count rows: %v", err)
	}
	if count != want {
		t.Fatalf("row count = %d, want %d", count, want)
	}
}

func TestListDriverRidesFiltersActiveAndTerminalTrips(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const passengerID = 101
	const driverID = 201
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)

	fixture.createRide(t, ctx, passengerID, driverID, "in_transit", 2500)
	completedRide := fixture.createRide(t, ctx, passengerID, driverID, "completed", 3000)
	cancelledRide := fixture.createRide(t, ctx, passengerID, driverID, "cancelled", 1500)
	createdAt := time.Now().UTC().Truncate(time.Second)
	if _, err := fixture.pool.Exec(ctx, `UPDATE rides SET created_at = $1 WHERE id IN ($2, $3)`, createdAt, completedRide, cancelledRide); err != nil {
		t.Fatalf("give terminal rides equal timestamps: %v", err)
	}
	if _, err := fixture.pool.Exec(ctx, `
INSERT INTO reviews (ride_id, driver_id, passenger_id, rating, comment)
VALUES ($1, $2, $3, 4.5, 'Smooth trip')`, completedRide, driverID, passengerID); err != nil {
		t.Fatalf("seed the passenger review: %v", err)
	}

	historyTrips, err := fixture.store.DriverTrips(ctx, driverID, domain.TripHistoryQuery{
		Limit:      10,
		Offset:     0,
		ActiveOnly: false,
	})
	if err != nil {
		t.Fatalf("DriverTrips(active_only=false) error: %v", err)
	}
	if len(historyTrips) != 2 {
		t.Fatalf("historyTrips len = %d, want 2", len(historyTrips))
	}
	if historyTrips[0].ID != cancelledRide || historyTrips[1].ID != completedRide {
		t.Fatalf("terminal history order = %d, %d; want %d, %d", historyTrips[0].ID, historyTrips[1].ID, cancelledRide, completedRide)
	}
	for _, page := range []struct {
		name  string
		query domain.TripHistoryQuery
	}{
		{"offset", domain.TripHistoryQuery{Limit: 1, Offset: 1}},
		{"cursor", domain.TripHistoryQuery{Limit: 1, BeforeCreatedAt: createdAt, BeforeID: cancelledRide}},
	} {
		t.Run(page.name, func(t *testing.T) {
			trips, err := fixture.store.DriverTrips(ctx, driverID, page.query)
			if err != nil {
				t.Fatalf("fetch next history page: %v", err)
			}
			if len(trips) != 1 || trips[0].ID != completedRide {
				t.Fatalf("next history page = %+v, want only ride %d", trips, completedRide)
			}
			if trips[0].PassengerRating != 4.5 || trips[0].PassengerFeedback != "Smooth trip" {
				t.Fatalf("missing passenger review in paginated ride: %+v", trips[0])
			}
		})
	}

	activeTrips, err := fixture.store.DriverTrips(ctx, driverID, domain.TripHistoryQuery{
		Limit:      10,
		Offset:     0,
		ActiveOnly: true,
	})
	if err != nil {
		t.Fatalf("DriverTrips(active_only=true) error: %v", err)
	}
	if len(activeTrips) != 1 {
		t.Fatalf("activeTrips len = %d, want 1", len(activeTrips))
	}
	if activeTrips[0].Status != "in_transit" {
		t.Fatalf("activeTrips[0].Status = %s, want in_transit", activeTrips[0].Status)
	}
}

func TestRideCreationRejectsPassengerWithOpenBidSession(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := context.Background()
	passengerID := 9301
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.createBidSession(t, ctx, passengerID)

	_, err := fixture.store.CreateRide(ctx, domain.Ride{
		PassengerID: passengerID,
		Status:      string(domain.RideRequested),
		FareAmount:  2500,
	})
	if !errors.Is(err, domain.ErrActiveBooking) {
		t.Fatalf("CreateRide() error = %v, want %v", err, domain.ErrActiveBooking)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE passenger_id = $1`, passengerID, 0)
}

func TestReplayAcceptedOfferReturnsOriginalRideNotUnrelatedRide(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := context.Background()
	passengerID := 9401
	driverID := 9402
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)

	session1ID := fixture.createBidSession(t, ctx, passengerID)
	offer1ID := fixture.createBidOffer(t, ctx, session1ID, driverID)

	acceptance1, err := fixture.dispatchStore.AcceptOffer(ctx, session1ID, offer1ID, passengerID)
	if err != nil {
		t.Fatalf("first AcceptOffer() error = %v", err)
	}
	ride1ID := acceptance1.Ride.ID

	replayActive, err := fixture.dispatchStore.AcceptOffer(ctx, session1ID, offer1ID, passengerID)
	if err != nil {
		t.Fatalf("replay AcceptOffer() while R1 active error = %v", err)
	}
	if replayActive.Ride.ID != ride1ID {
		t.Fatalf("replayed ride ID = %d, want original ride %d", replayActive.Ride.ID, ride1ID)
	}

	if _, err := fixture.pool.Exec(ctx, `UPDATE rides SET status = 'completed', completed_at = CURRENT_TIMESTAMP WHERE id = $1`, ride1ID); err != nil {
		t.Fatalf("complete ride 1: %v", err)
	}

	session2ID := fixture.createBidSession(t, ctx, passengerID)
	offer2ID := fixture.createBidOffer(t, ctx, session2ID, driverID)

	acceptance2, err := fixture.dispatchStore.AcceptOffer(ctx, session2ID, offer2ID, passengerID)
	if err != nil {
		t.Fatalf("second AcceptOffer() error = %v", err)
	}
	ride2ID := acceptance2.Ride.ID
	if ride2ID == ride1ID {
		t.Fatalf("second ride ID = %d, want different from ride 1 %d", ride2ID, ride1ID)
	}

	replayCompleted, err := fixture.dispatchStore.AcceptOffer(ctx, session1ID, offer1ID, passengerID)
	if err != nil {
		t.Fatalf("replay AcceptOffer() for completed R1 error = %v", err)
	}
	if replayCompleted.Ride.ID != ride1ID {
		t.Fatalf("replayed ride ID = %d, want %d (must NOT return unrelated current ride %d)", replayCompleted.Ride.ID, ride1ID, ride2ID)
	}
}

func TestAcceptedRideCapturesDriverRatingSnapshot(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := context.Background()
	passengerID := 9501
	driverID := 9502
	fixture.seedPassenger(t, ctx, passengerID)
	fixture.seedDriver(t, ctx, driverID)

	sessionID := fixture.createBidSession(t, ctx, passengerID)
	offerID := fixture.createBidOffer(t, ctx, sessionID, driverID)

	acceptance, err := fixture.dispatchStore.AcceptOffer(ctx, sessionID, offerID, passengerID)
	if err != nil {
		t.Fatalf("AcceptOffer() error = %v", err)
	}
	if acceptance.Ride.DriverRating != 4.8 {
		t.Fatalf("acceptance.Ride.DriverRating = %f, want 4.8", acceptance.Ride.DriverRating)
	}

	var storedRating float64
	if err := fixture.pool.QueryRow(ctx, `SELECT driver_rating FROM rides WHERE id = $1`, acceptance.Ride.ID).Scan(&storedRating); err != nil {
		t.Fatalf("read stored driver rating: %v", err)
	}
	if storedRating != 4.8 {
		t.Fatalf("stored driver_rating in rides = %f, want 4.8", storedRating)
	}

	if _, err := fixture.pool.Exec(ctx, `UPDATE driver_profiles SET rating = 3.5 WHERE user_id = $1`, driverID); err != nil {
		t.Fatalf("update driver rating in profile: %v", err)
	}

	if err := fixture.pool.QueryRow(ctx, `SELECT driver_rating FROM rides WHERE id = $1`, acceptance.Ride.ID).Scan(&storedRating); err != nil {
		t.Fatalf("re-read stored driver rating: %v", err)
	}
	if storedRating != 4.8 {
		t.Fatalf("stored driver_rating changed to %f, want immutable 4.8", storedRating)
	}

	if _, err := fixture.pool.Exec(ctx, `UPDATE rides SET status = 'completed', completed_at = CURRENT_TIMESTAMP WHERE id = $1`, acceptance.Ride.ID); err != nil {
		t.Fatalf("complete ride: %v", err)
	}

	tripID := fixture.createRide(t, ctx, passengerID, 0, string(domain.RideRequested), 3000)
	acceptedTrip, err := fixture.store.AcceptRide(ctx, tripID, driverID)
	if err != nil {
		t.Fatalf("AcceptRide() error = %v", err)
	}
	if acceptedTrip.DriverRating != 3.5 {
		t.Fatalf("acceptedTrip.DriverRating = %f, want 3.5", acceptedTrip.DriverRating)
	}
	if err := fixture.pool.QueryRow(ctx, `SELECT driver_rating FROM rides WHERE id = $1`, tripID).Scan(&storedRating); err != nil {
		t.Fatalf("read direct ride driver_rating: %v", err)
	}
	if storedRating != 3.5 {
		t.Fatalf("stored direct ride driver_rating = %f, want 3.5", storedRating)
	}
}

func TestDriverCapacityMigrationPreservesBookingsAndGuardsRollback(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	migrate := func(direction string) error {
		sql, err := os.ReadFile("../../../db/migrations/2026102501_driver_booking_capacity." + direction + ".sql")
		if err != nil {
			return err
		}
		_, err = fixture.pool.Exec(ctx, string(sql))
		return err
	}
	fixture.seedDriver(t, ctx, 601)
	fixture.seedPassenger(t, ctx, 501)
	fixture.seedPassenger(t, ctx, 502)
	first := fixture.createRide(t, ctx, 501, 601, "accepted", 2000)
	if err := migrate("down"); err != nil {
		t.Fatal(err)
	}
	if err := migrate("up"); err != nil {
		t.Fatal(err)
	}
	second := fixture.createRide(t, ctx, 502, 601, "in_transit", 2000)
	if err := migrate("down"); err == nil {
		t.Fatal("rollback must refuse multiple active bookings")
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE driver_id = $1`, 601, 2)
	if _, err := fixture.pool.Exec(ctx, `UPDATE rides SET status = 'completed' WHERE id = $1`, second); err != nil {
		t.Fatal(err)
	}
	if err := migrate("down"); err != nil {
		t.Fatal(err)
	}
	assertRowCount(t, ctx, fixture.pool, `SELECT count(*) FROM rides WHERE id = $1 AND status = 'accepted'`, first, 1)
	if err := migrate("up"); err != nil {
		t.Fatal(err)
	}
}

func TestConcurrentDriverReviewsKeepTheProfileRatingExact(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	reviews, err := reviewpostgres.NewReviewRepository(fixture.pool)
	if err != nil {
		t.Fatalf("create review persistence adapter: %v", err)
	}
	for iteration := range 10 {
		driverID := 3000 + iteration*20
		fixture.seedDriver(t, ctx, driverID)
		type submission struct{ rideID, passengerID int }
		submissions := make([]submission, 0, 8)
		for index := range 8 {
			passengerID := driverID + index + 1
			fixture.seedPassenger(t, ctx, passengerID)
			rideID := fixture.createRide(t, ctx, passengerID, driverID, "completed", 2000)
			submissions = append(submissions, submission{rideID, passengerID})
		}
		start := make(chan struct{})
		failures := make(chan error, len(submissions))
		var workers sync.WaitGroup
		for index, item := range submissions {
			workers.Go(func() {
				<-start
				_, err := reviews.CreateReview(ctx, reviewdomain.Review{
					RideID:      item.rideID,
					DriverID:    driverID,
					PassengerID: item.passengerID,
					Rating:      float64(1 + index%5),
				})
				if err != nil {
					failures <- err
				}
			})
		}
		close(start)
		workers.Wait()
		close(failures)
		for err := range failures {
			t.Fatalf("iteration %d: create review: %v", iteration, err)
		}
		var stored, average float64
		if err := fixture.pool.QueryRow(ctx, `
SELECT profile.rating, (SELECT AVG(rating) FROM reviews WHERE driver_id = $1)
FROM driver_profiles AS profile
WHERE profile.user_id = $1`, driverID).Scan(&stored, &average); err != nil {
			t.Fatalf("read driver rating: %v", err)
		}
		if stored != average {
			t.Fatalf("iteration %d: stored rating = %v, want review average %v", iteration, stored, average)
		}
	}
}
