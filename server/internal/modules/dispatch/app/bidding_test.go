package app_test

import (
	"context"
	"errors"
	"slices"
	"strings"
	"testing"
	"time"

	dispatchapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

type eventPublisherStub struct {
	events         []event.RealtimeEvent
	lastPublishErr error
	err            error
}

func (stub *eventPublisherStub) Publish(ctx context.Context, realtimeEvent event.RealtimeEvent) error {
	if ctx != nil {
		stub.lastPublishErr = ctx.Err()
	}
	stub.events = append(stub.events, realtimeEvent)
	return stub.err
}

type biddingStoreStub struct {
	session          dispatchdomain.BidSession
	offers           []dispatchdomain.BidOffer
	acceptance       dispatchapplication.OfferAcceptance
	placeErr         error
	acceptErr        error
	acceptedOfferID  int
	cancelSessionErr error
	cancelOfferErr   error
	declineErr       error
	sessionReads     int
}

func (stub *biddingStoreStub) CreateSession(_ context.Context, session dispatchdomain.BidSession) (dispatchdomain.BidSession, error) {
	stub.session = session
	stub.session.ID = 55
	return stub.session, nil
}
func (stub *biddingStoreStub) ActiveSessions(context.Context, *int) ([]dispatchdomain.BidSession, error) {
	return nil, nil
}
func (stub *biddingStoreStub) Offers(context.Context, int) ([]dispatchdomain.BidOffer, error) {
	return stub.offers, nil
}
func (stub *biddingStoreStub) PlaceOffer(_ context.Context, offer dispatchdomain.BidOffer) (dispatchdomain.BidOffer, error) {
	if stub.placeErr != nil {
		return dispatchdomain.BidOffer{}, stub.placeErr
	}
	return offer, nil
}
func (stub *biddingStoreStub) AcceptOffer(
	_ context.Context,
	_ int,
	offerID int,
	_ int,
) (dispatchapplication.OfferAcceptance, error) {
	if stub.acceptErr != nil {
		return dispatchapplication.OfferAcceptance{}, stub.acceptErr
	}
	stub.acceptedOfferID = offerID
	return stub.acceptance, nil
}
func (stub *biddingStoreStub) CancelSession(context.Context, int, int) (dispatchdomain.BidSession, error) {
	return dispatchdomain.BidSession{}, stub.cancelSessionErr
}
func (stub *biddingStoreStub) CancelOffer(context.Context, int, int) (dispatchdomain.BidOffer, error) {
	return dispatchdomain.BidOffer{}, stub.cancelOfferErr
}
func (stub *biddingStoreStub) Session(context.Context, int) (dispatchdomain.BidSession, error) {
	stub.sessionReads++
	return stub.session, nil
}

type activeRideCheckerStub struct {
	hasActive bool
	err       error
	checkedID int
}

func (stub *activeRideCheckerStub) HasActivePassengerRide(_ context.Context, passengerID int) (bool, error) {
	stub.checkedID = passengerID
	return stub.hasActive, stub.err
}

func TestCreateSessionRejectsPassengerWithActiveRide(t *testing.T) {
	store := &biddingStoreStub{}
	checker := &activeRideCheckerStub{hasActive: true}
	routeResolved := false
	fareCalculated := false

	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:             store,
		ActiveRideChecker: checker,
		ResolveRoute: func(
			context.Context,
			float64,
			float64,
			float64,
			float64,
			float64,
			float64,
		) (dispatchapplication.RouteMetrics, error) {
			routeResolved = true
			return dispatchapplication.RouteMetrics{DistanceKm: 5, DurationMinutes: 15}, nil
		},
		CalculateFare: func(dispatchapplication.FareQuery) int64 {
			fareCalculated = true
			return 3500
		},
	})

	_, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
	})
	if !errors.Is(err, ridedomain.ErrActiveBooking) {
		t.Fatalf("CreateSession error = %v, want %v", err, ridedomain.ErrActiveBooking)
	}
	if checker.checkedID != 101 {
		t.Fatalf("checked passenger ID = %d, want 101", checker.checkedID)
	}
	if routeResolved {
		t.Fatal("expected route resolution NOT to run when passenger has an active ride")
	}
	if fareCalculated {
		t.Fatal("expected fare calculation NOT to run when passenger has an active ride")
	}
	if store.session.ID != 0 {
		t.Fatal("expected session NOT to be persisted when passenger has an active ride")
	}
}

func TestCreateSessionUsesServerOwnedStatusAndExpiration(t *testing.T) {
	store := &biddingStoreStub{}
	now := time.Date(2026, time.October, 5, 10, 0, 0, 0, time.UTC)
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(
			context.Context,
			float64,
			float64,
			float64,
			float64,
			float64,
			float64,
		) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 4, DurationMinutes: 12}, nil
		},
		CalculateFare: func(dispatchapplication.FareQuery) int64 { return 3500 },
		Config:        dispatchapplication.DefaultConfig(),
		Now:           func() time.Time { return now },
	})

	created, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
		Status:           "accepted",
		ExpiresAt:        now.Add(24 * time.Hour),
	})
	if err != nil {
		t.Fatalf("CreateSession() error = %v", err)
	}
	if created.Status != "open" {
		t.Fatalf("status = %q, want open", created.Status)
	}
	if want := now.Add(30 * time.Second); !created.ExpiresAt.Equal(want) {
		t.Fatalf("expiration = %v, want %v", created.ExpiresAt, want)
	}
}

func TestCreateSessionUsesAuthoritativeRouteAndCustomFare(t *testing.T) {
	store := &biddingStoreStub{}
	customFare := int64(5000)
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(
			_ context.Context,
			_, _, _, _ float64,
			_, _ float64,
		) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 4, DurationMinutes: 20}, nil
		},
		CalculateFare: func(query dispatchapplication.FareQuery) int64 {
			if query.DistanceKm != 4 || query.DurationMinutes != 20 {
				t.Fatalf("fare inputs = (%.2f km, %.2f min), want (4, 20)", query.DistanceKm, query.DurationMinutes)
			}
			return 4000
		},
	})

	created, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
		DistanceKm:       0.01,
		DurationMinutes:  0.01,
		CustomFareAmount: &customFare,
	})
	if err != nil {
		t.Fatalf("CreateSession() error = %v", err)
	}
	if created.DistanceKm != 4 || created.DurationMinutes != 20 || created.OfferedFareAmount != customFare {
		t.Fatalf("created session = %+v, want authoritative metrics and custom fare", created)
	}
}

func TestCreateSessionPricesPickupAndDeclaredDiscount(t *testing.T) {
	store := &biddingStoreStub{}
	var priced dispatchapplication.FareQuery
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 5.3, DurationMinutes: 12}, nil
		},
		CalculateFare: func(query dispatchapplication.FareQuery) int64 {
			priced = query
			return 3500
		},
	})

	created, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   7.8256,
		PickupLongitude:  123.4596,
		DropoffLatitude:  7.8257,
		DropoffLongitude: 123.4370,
		FareDiscount:     ridedomain.FareDiscountStudent,
		PassengerCount:   3,
	})
	if err != nil {
		t.Fatalf("CreateSession() error = %v", err)
	}
	if priced.PickupLatitude != 7.8256 || priced.PickupLongitude != 123.4596 ||
		priced.Discount != ridedomain.FareDiscountStudent || priced.DistanceKm != 5.3 ||
		priced.PassengerCount != 3 {
		t.Fatalf("fare query = %+v, want pickup, authoritative distance, student discount, and three people", priced)
	}
	if created.OfferedFareAmount != 3500 || created.FareDiscount != ridedomain.FareDiscountStudent {
		t.Fatalf("created session = %+v, want discounted fare and declared category", created)
	}
}

func TestCreateSessionRejectsCustomFareBelowMinimum(t *testing.T) {
	store := &biddingStoreStub{}
	customFare := int64(3999)
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 4, DurationMinutes: 20}, nil
		},
		CalculateFare: func(dispatchapplication.FareQuery) int64 { return 4000 },
	})

	_, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
		CustomFareAmount: &customFare,
	})
	if !errors.Is(err, dispatchdomain.ErrInvalidFareOffer) {
		t.Fatalf("CreateSession() error = %v, want %v", err, dispatchdomain.ErrInvalidFareOffer)
	}
	if store.session.ID != 0 {
		t.Fatal("invalid custom fare must not persist a session")
	}
}

func TestCreateSessionPreservesRouteResolutionError(t *testing.T) {
	store := &biddingStoreStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{}, context.Canceled
		},
		CalculateFare: func(dispatchapplication.FareQuery) int64 { return 4000 },
	})

	_, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
	})
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("CreateSession() error = %v, want context cancellation", err)
	}
	if store.session.ID != 0 {
		t.Fatal("session must not be persisted when route resolution fails")
	}
}

func TestCreateSessionPublishesToPassengerAndTargetDriver(t *testing.T) {
	store := &biddingStoreStub{}
	publisher := &eventPublisherStub{}
	targetDriverID := 303
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 5, DurationMinutes: 15}, nil
		},
		CalculateFare:  func(dispatchapplication.FareQuery) int64 { return 3500 },
		EventPublisher: publisher,
	})

	created, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
		TargetDriverID:   &targetDriverID,
	})
	if err != nil {
		t.Fatalf("CreateSession() error = %v", err)
	}
	if len(publisher.events) != 1 {
		t.Fatalf("published event count = %d, want 1", len(publisher.events))
	}
	published := publisher.events[0]
	if published.Type != event.RideOfferCreated || published.Scope.PassengerID != "101" ||
		published.Scope.DriverID != "303" || published.Scope.DriverPool {
		t.Fatalf("published event = %+v", published)
	}
	publishedSession, ok := published.Payload["session"].(dispatchdomain.BidSession)
	if !ok || publishedSession.ID != created.ID || publishedSession.PassengerID != created.PassengerID {
		t.Fatalf("published session = %#v, want %+v", published.Payload["session"], created)
	}
}

func TestCreateOpenSessionPublishesToDriverPool(t *testing.T) {
	store := &biddingStoreStub{}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: store,
		ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 5, DurationMinutes: 15}, nil
		},
		CalculateFare:  func(dispatchapplication.FareQuery) int64 { return 3500 },
		EventPublisher: publisher,
	})

	_, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
	})
	if err != nil {
		t.Fatalf("CreateSession() error = %v", err)
	}
	if len(publisher.events) != 1 {
		t.Fatalf("published event count = %d, want 1", len(publisher.events))
	}
	published := publisher.events[0]
	if published.Type != event.RideOfferCreated || published.Scope.PassengerID != "101" ||
		published.Scope.DriverID != "" || !published.Scope.DriverPool {
		t.Fatalf("published event = %+v", published)
	}
}

func TestPlaceOfferRecoversAnIdempotentDuplicate(t *testing.T) {
	existing := dispatchdomain.BidOffer{
		ID:                 7,
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 5500,
		Status:             "pending",
	}
	store := &biddingStoreStub{
		offers:   []dispatchdomain.BidOffer{existing},
		placeErr: dispatchdomain.ErrDuplicateBid,
	}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

	created, err := service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          existing.SessionID,
		DriverID:           existing.DriverID,
		ProposedFareAmount: existing.ProposedFareAmount,
	})
	if err != nil {
		t.Fatalf("PlaceOffer() error = %v", err)
	}
	if created != existing {
		t.Fatalf("recovered offer = %+v, want %+v", created, existing)
	}
}

func TestPlaceOfferReadsTheSessionOnceAndNotifiesItsPassenger(t *testing.T) {
	store := &biddingStoreStub{session: dispatchdomain.BidSession{
		ID: 10, PassengerID: 101, OfferedFareAmount: 5000, Status: "open",
	}}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          store,
		EventPublisher: publisher,
	})

	if _, err := service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID: 10, DriverID: 303,
	}); err != nil {
		t.Fatalf("PlaceOffer() error = %v", err)
	}
	if store.sessionReads != 1 {
		t.Fatalf("session reads = %d, want 1", store.sessionReads)
	}
	if len(publisher.events) != 1 || publisher.events[0].Scope.PassengerID != "101" ||
		publisher.events[0].Scope.DriverID != "303" {
		t.Fatalf("published events = %+v, want one event for passenger 101 and driver 303", publisher.events)
	}
}

func TestRequestedDriverIsMatchedWithoutThePassengersApp(t *testing.T) {
	const driverID = 303
	target := driverID
	session := dispatchdomain.BidSession{
		ID: 10, PassengerID: 101, OfferedFareAmount: 5000, Status: "open", TargetDriverID: &target,
	}
	matchedDriver := driverID
	acceptance := dispatchapplication.OfferAcceptance{
		Session: session,
		Offer:   dispatchdomain.BidOffer{ID: 7, SessionID: 10, DriverID: driverID, ProposedFareAmount: 5000, Status: "accepted"},
		Ride:    ridedomain.Ride{ID: 70, PassengerID: 101, DriverID: &matchedDriver, Status: "accepted"},
	}
	openSession := session
	openSession.TargetDriverID = nil

	for name, test := range map[string]struct {
		session   dispatchdomain.BidSession
		fare      int64
		acceptErr error
		status    string
		events    []event.Type
	}{
		"requested fare":  {session: session, fare: 5000, status: "accepted", events: []event.Type{event.RideMatched, event.RideOfferUpdated}},
		"higher fare":     {session: session, fare: 6000, status: "pending", events: []event.Type{event.RideOfferUpdated}},
		"open request":    {session: openSession, fare: 5000, status: "pending", events: []event.Type{event.RideOfferUpdated}},
		"match not saved": {session: session, fare: 5000, acceptErr: ridedomain.ErrActiveBooking, status: "pending", events: []event.Type{event.RideOfferUpdated}},
	} {
		t.Run(name, func(t *testing.T) {
			store := &biddingStoreStub{session: test.session, acceptance: acceptance, acceptErr: test.acceptErr}
			publisher := &eventPublisherStub{}
			service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store, EventPublisher: publisher})

			offer, err := service.PlaceOffer(t.Context(), dispatchdomain.BidOffer{
				ID: 7, SessionID: 10, DriverID: driverID, ProposedFareAmount: test.fare,
			})
			if err != nil || offer.Status != test.status {
				t.Fatalf("PlaceOffer() = %+v, %v; want status %q", offer, err, test.status)
			}
			published := []event.Type{}
			for _, item := range publisher.events {
				published = append(published, item.Type)
			}
			if !slices.Equal(published, test.events) {
				t.Fatalf("events = %v, want %v", published, test.events)
			}
			if matched := store.acceptedOfferID == 7; matched != (test.status == "accepted") {
				t.Fatalf("accepted offer = %d", store.acceptedOfferID)
			}
		})
	}
}

func TestPlaceOfferKeepsDuplicateErrorForDifferentFare(t *testing.T) {
	store := &biddingStoreStub{
		offers: []dispatchdomain.BidOffer{{
			SessionID:          10,
			DriverID:           42,
			ProposedFareAmount: 5500,
			Status:             "pending",
		}},
		placeErr: dispatchdomain.ErrDuplicateBid,
	}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

	_, err := service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 6000,
	})
	if !errors.Is(err, dispatchdomain.ErrDuplicateBid) {
		t.Fatalf("PlaceOffer() error = %v, want %v", err, dispatchdomain.ErrDuplicateBid)
	}
}

func TestPlaceOfferEnforcesFareBounds(t *testing.T) {
	session := dispatchdomain.BidSession{
		ID:                10,
		OfferedFareAmount: 20000,
	}
	store := &biddingStoreStub{session: session}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

	_, err := service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 10000,
	})
	if !errors.Is(err, dispatchdomain.ErrInvalidFareOffer) {
		t.Fatalf("expected ErrInvalidFareOffer for low bid, got %v", err)
	}

	_, err = service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 45000,
	})
	if !errors.Is(err, dispatchdomain.ErrInvalidFareOffer) {
		t.Fatalf("expected ErrInvalidFareOffer for high bid, got %v", err)
	}

	_, err = service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 25000,
	})
	if err != nil {
		t.Fatalf("expected success for valid bid, got %v", err)
	}

	store.session.OfferedFareAmount = 300000
	_, err = service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 550000,
	})
	if !errors.Is(err, dispatchdomain.ErrInvalidFareOffer) {
		t.Fatalf("expected ErrInvalidFareOffer for exceeding absolute 500000 cap, got %v", err)
	}
}

func TestPlaceOfferAllowsAdvertisedShortTripFare(t *testing.T) {
	session := dispatchdomain.BidSession{
		ID:                15,
		OfferedFareAmount: 2850,
	}
	store := &biddingStoreStub{session: session}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

	offer, err := service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          15,
		DriverID:           42,
		ProposedFareAmount: 2850,
	})
	if err != nil {
		t.Fatalf("expected success when driver offers advertised short-trip fare 2850, got %v", err)
	}
	if offer.ProposedFareAmount != 2850 {
		t.Fatalf("expected offer fare 2850, got %d", offer.ProposedFareAmount)
	}

	defaultOffer, err := service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          15,
		DriverID:           42,
		ProposedFareAmount: 0,
	})
	if err != nil {
		t.Fatalf("expected success when driver submits default zero fare on short-trip, got %v", err)
	}
	if defaultOffer.ProposedFareAmount != 2850 {
		t.Fatalf("expected default offer fare to resolve to 2850, got %d", defaultOffer.ProposedFareAmount)
	}

	_, err = service.PlaceOffer(context.Background(), dispatchdomain.BidOffer{
		SessionID:          15,
		DriverID:           42,
		ProposedFareAmount: 2500,
	})
	if !errors.Is(err, dispatchdomain.ErrInvalidFareOffer) {
		t.Fatalf("expected ErrInvalidFareOffer for offer below minimum fare, got %v", err)
	}
}

func TestAcceptOfferPublishesRideMatchedEvent(t *testing.T) {
	store := &biddingStoreStub{}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          store,
		EventPublisher: publisher,
	})

	_, _, _, err := service.AcceptOffer(context.Background(), 10, 20, 101)
	if err != nil {
		t.Fatalf("AcceptOffer error = %v", err)
	}
	if len(publisher.events) != 1 || publisher.events[0].Type != event.RideMatched {
		t.Fatalf("published events = %#v, want one ride matched event", publisher.events)
	}
}

func TestAcceptOfferSkipsEventPublicationOnReplay(t *testing.T) {
	store := &biddingStoreStub{acceptance: dispatchapplication.OfferAcceptance{
		Session:  dispatchdomain.BidSession{ID: 10, PassengerID: 101, Status: "accepted"},
		Offer:    dispatchdomain.BidOffer{ID: 20, SessionID: 10, DriverID: 303, Status: "accepted"},
		Ride:     ridedomain.Ride{ID: 55, PassengerID: 101, Status: "completed"},
		Replayed: true,
	}}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          store,
		EventPublisher: publisher,
	})

	session, offer, ride, err := service.AcceptOffer(context.Background(), 10, 20, 101)
	if err != nil || session.ID != 10 || offer.ID != 20 || ride.ID != 55 {
		t.Fatalf("AcceptOffer(replay) = (%+v, %+v, %+v, %v)", session, offer, ride, err)
	}
	if len(publisher.events) != 0 {
		t.Fatalf("replayed AcceptOffer published %d events, want 0", len(publisher.events))
	}
}

func TestAcceptOfferPublishesRejectedCompetingOfferToItsDriver(t *testing.T) {
	rejectedOffer := dispatchdomain.BidOffer{
		ID:        21,
		SessionID: 10,
		DriverID:  404,
		Status:    "rejected",
	}
	store := &biddingStoreStub{acceptance: dispatchapplication.OfferAcceptance{
		Session:        dispatchdomain.BidSession{ID: 10, PassengerID: 101},
		Offer:          dispatchdomain.BidOffer{ID: 20, SessionID: 10, DriverID: 303, Status: "accepted"},
		Ride:           ridedomain.Ride{ID: 55, PassengerID: 101},
		RejectedOffers: []dispatchdomain.BidOffer{rejectedOffer},
	}}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          store,
		EventPublisher: publisher,
	})

	if _, _, _, err := service.AcceptOffer(context.Background(), 10, 20, 101); err != nil {
		t.Fatalf("AcceptOffer() error = %v", err)
	}
	if len(publisher.events) != 2 {
		t.Fatalf("published events = %#v, want match and one competing-offer update", publisher.events)
	}
	updated := publisher.events[1]
	if updated.Type != event.RideOfferUpdated || updated.Scope.DriverID != "404" ||
		updated.Scope.PassengerID != "" || updated.Scope.DriverPool {
		t.Fatalf("competing-offer event scope = %+v, want only driver 404", updated)
	}
	wantPayload := map[string]any{
		"offer_id":   rejectedOffer.ID,
		"session_id": rejectedOffer.SessionID,
		"reason":     "another_driver_selected",
	}
	for key, want := range wantPayload {
		if got := updated.Payload[key]; got != want {
			t.Errorf("competing-offer payload[%q] = %#v, want %#v", key, got, want)
		}
	}
}

func TestAcceptOfferPublishesWithdrawnOutstandingOffers(t *testing.T) {
	withdrawnSession := dispatchdomain.BidSession{ID: 33, PassengerID: 202}
	withdrawnOffer := dispatchdomain.BidOffer{
		ID:        44,
		SessionID: withdrawnSession.ID,
		DriverID:  303,
		Status:    "rejected",
	}
	store := &biddingStoreStub{acceptance: dispatchapplication.OfferAcceptance{
		Session: dispatchdomain.BidSession{ID: 10, PassengerID: 101},
		Offer:   dispatchdomain.BidOffer{ID: 20, SessionID: 10, DriverID: 303, Status: "accepted"},
		Ride:    ridedomain.Ride{ID: 55, PassengerID: 101},
		WithdrawnOffers: []dispatchdomain.BidOfferWithdrawal{
			{Session: withdrawnSession, Offer: withdrawnOffer},
		},
	}}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          store,
		EventPublisher: publisher,
	})

	if _, _, _, err := service.AcceptOffer(context.Background(), 10, 20, 101); err != nil {
		t.Fatalf("AcceptOffer() error = %v", err)
	}
	if len(publisher.events) != 2 {
		t.Fatalf("published events = %#v, want matched and withdrawn offer events", publisher.events)
	}
	withdrawal := publisher.events[1]
	if withdrawal.Type != event.RideOfferUpdated || withdrawal.Scope.PassengerID != "202" ||
		withdrawal.Scope.DriverID != "303" || withdrawal.Scope.DriverPool {
		t.Fatalf("withdrawal event = %+v", withdrawal)
	}
	if withdrawal.Payload["offer"] != withdrawnOffer || withdrawal.Payload["reason"] != "driver_unavailable" {
		t.Fatalf("withdrawal payload = %#v", withdrawal.Payload)
	}
}

func TestSessionCopiesOffersAtTheApplicationBoundary(t *testing.T) {
	store := &biddingStoreStub{offers: []dispatchdomain.BidOffer{{ID: 7, Status: "pending"}}}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

	session, err := service.Session(context.Background(), 10)
	if err != nil {
		t.Fatalf("Session() error = %v", err)
	}
	session.Offers[0].Status = "mutated"
	if store.offers[0].Status != "pending" {
		t.Fatalf("store offers were mutated through returned session: %#v", store.offers)
	}
}

func TestCancelSessionRecoversAnAlreadyCancelledSession(t *testing.T) {
	existing := dispatchdomain.BidSession{ID: 10, PassengerID: 101, Status: "cancelled"}
	store := &biddingStoreStub{
		session:          existing,
		cancelSessionErr: errors.New("response lost after cancellation"),
	}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store, EventPublisher: publisher})

	recovered, err := service.CancelSession(context.Background(), existing.ID, existing.PassengerID)
	if err != nil {
		t.Fatalf("CancelSession() error = %v", err)
	}
	if recovered.ID != existing.ID ||
		recovered.PassengerID != existing.PassengerID ||
		recovered.Status != existing.Status {
		t.Fatalf("recovered session = %+v, want %+v", recovered, existing)
	}
	if len(publisher.events) != 0 {
		t.Fatalf("replayed cancellation published %d events, want 0", len(publisher.events))
	}
}

func TestCancelOfferRecoversAnAlreadyRejectedOffer(t *testing.T) {
	existing := dispatchdomain.BidOffer{
		ID:        20,
		SessionID: 10,
		DriverID:  42,
		Status:    "rejected",
	}
	store := &biddingStoreStub{
		offers:         []dispatchdomain.BidOffer{existing},
		cancelOfferErr: errors.New("response lost after cancellation"),
	}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store, EventPublisher: publisher})

	recovered, err := service.CancelOffer(context.Background(), existing.SessionID, existing.DriverID)
	if err != nil {
		t.Fatalf("CancelOffer() error = %v", err)
	}
	if recovered != existing {
		t.Fatalf("recovered offer = %+v, want %+v", recovered, existing)
	}
	if len(publisher.events) != 0 {
		t.Fatalf("replayed cancellation published %d events, want 0", len(publisher.events))
	}
}

func TestCreateSessionRejectsIdenticalPickupAndDropoff(t *testing.T) {
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store: &biddingStoreStub{},
		ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
			return dispatchapplication.RouteMetrics{DistanceKm: 0, DurationMinutes: 0}, nil
		},
		CalculateFare: func(dispatchapplication.FareQuery) int64 { return 2500 },
	})

	_, err := service.CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.5,
		DropoffLongitude: 121.0,
	})
	if !errors.Is(err, ridedomain.ErrInvalidTrip) {
		t.Fatalf("CreateSession error = %v, want %v", err, ridedomain.ErrInvalidTrip)
	}
}

func (stub *biddingStoreStub) DeclineSession(context.Context, int, int) (dispatchdomain.BidSession, error) {
	return stub.session, stub.declineErr
}

func TestDeclineSessionPublishesTargetedTerminalState(t *testing.T) {
	driverID := 303
	store := &biddingStoreStub{session: dispatchdomain.BidSession{ID: 55, PassengerID: 101, TargetDriverID: &driverID, Status: "declined"}}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store, EventPublisher: publisher})
	for range 2 {
		session, err := service.DeclineSession(t.Context(), 55, driverID)
		if err != nil || session.Status != "declined" {
			t.Fatalf("decline = %+v, %v", session, err)
		}
	}
	if len(publisher.events) != 2 {
		t.Fatalf("events = %d", len(publisher.events))
	}
	for _, published := range publisher.events {
		if published.Type != event.RideOfferUpdated || published.Scope.PassengerID != "101" || published.Scope.DriverID != "303" || published.Scope.DriverPool {
			t.Fatalf("event = %+v", published)
		}
		session, ok := published.Payload["session"].(dispatchdomain.BidSession)
		if !ok || session.Status != "declined" {
			t.Fatalf("payload = %+v", published.Payload)
		}
	}
}

func TestDeclineSessionDoesNotPublishFailedMutation(t *testing.T) {
	for _, expected := range []error{dispatchdomain.ErrUnauthorizedSession, dispatchdomain.ErrSessionClosed, dispatchdomain.ErrSessionNotFound} {
		t.Run(expected.Error(), func(t *testing.T) {
			publisher := &eventPublisherStub{}
			service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: &biddingStoreStub{declineErr: expected}, EventPublisher: publisher})
			_, err := service.DeclineSession(t.Context(), 55, 303)
			if !errors.Is(err, expected) || len(publisher.events) != 0 {
				t.Fatalf("decline = %v, events %+v", err, publisher.events)
			}
		})
	}
}

func TestCreateSessionRejectsInvalidTargetDriverAndExcessiveCustomFare(t *testing.T) {
	newService := func() *dispatchapplication.Service {
		return dispatchapplication.NewService(dispatchapplication.Dependencies{
			Store: &biddingStoreStub{},
			ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
				return dispatchapplication.RouteMetrics{DistanceKm: 5, DurationMinutes: 15}, nil
			},
			CalculateFare: func(dispatchapplication.FareQuery) int64 { return 4000 },
		})
	}

	for _, badTarget := range []int{0, -5, 101} {
		target := badTarget
		_, err := newService().CreateSession(context.Background(), dispatchdomain.BidSession{
			PassengerID:      101,
			PickupLatitude:   14.5,
			PickupLongitude:  121.0,
			DropoffLatitude:  14.6,
			DropoffLongitude: 121.1,
			TargetDriverID:   &target,
		})
		if !errors.Is(err, ridedomain.ErrInvalidTrip) {
			t.Fatalf("TargetDriverID=%d error = %v, want ErrInvalidTrip", badTarget, err)
		}
	}

	excessive := int64(5_000_01)
	_, err := newService().CreateSession(context.Background(), dispatchdomain.BidSession{
		PassengerID:      101,
		PickupLatitude:   14.5,
		PickupLongitude:  121.0,
		DropoffLatitude:  14.6,
		DropoffLongitude: 121.1,
		CustomFareAmount: &excessive,
	})
	if !errors.Is(err, dispatchdomain.ErrInvalidFareOffer) {
		t.Fatalf("excessive custom fare error = %v, want ErrInvalidFareOffer", err)
	}
}

func TestPlaceAndCancelOfferDoNotBroadcastToDriverPoolAndDetachPublishContext(t *testing.T) {
	store := &biddingStoreStub{
		session: dispatchdomain.BidSession{
			ID:                10,
			PassengerID:       101,
			OfferedFareAmount: 10000,
			Status:            "open",
		},
	}
	publisher := &eventPublisherStub{}
	service := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          store,
		EventPublisher: publisher,
	})

	canceledCtx, cancel := context.WithCancel(context.Background())
	cancel()

	if _, err := service.PlaceOffer(canceledCtx, dispatchdomain.BidOffer{
		SessionID:          10,
		DriverID:           42,
		ProposedFareAmount: 10000,
	}); err != nil {
		t.Fatalf("PlaceOffer() error = %v", err)
	}
	if _, err := service.CancelOffer(canceledCtx, 10, 42); err != nil {
		t.Fatalf("CancelOffer() error = %v", err)
	}
	if len(publisher.events) != 2 {
		t.Fatalf("published event count = %d, want 2", len(publisher.events))
	}
	for index, published := range publisher.events {
		if published.Scope.DriverPool {
			t.Fatalf("event[%d] leaked to DriverPool: %+v", index, published.Scope)
		}
		if published.Scope.PassengerID != "101" {
			t.Fatalf("event[%d] PassengerID = %q, want 101", index, published.Scope.PassengerID)
		}
	}
	if publisher.events[0].Scope.DriverID != "42" {
		t.Fatalf("PlaceOffer DriverID = %q, want 42", publisher.events[0].Scope.DriverID)
	}
	if publisher.lastPublishErr != nil {
		t.Fatalf("publish context observed caller cancellation: %v", publisher.lastPublishErr)
	}
}

func TestSessionForViewerAndOffersForViewerAuthorizeAccess(t *testing.T) {
	targetDriver := 10
	acceptedDriver := 12

	t.Run("direct session access", func(t *testing.T) {
		store := &biddingStoreStub{
			session: dispatchdomain.BidSession{
				ID:             1,
				PassengerID:    5,
				TargetDriverID: &targetDriver,
			},
		}
		service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

		if _, err := service.SessionForViewer(context.Background(), 1, 5, "passenger"); err != nil {
			t.Fatalf("owner passenger view failed: %v", err)
		}
		if _, err := service.SessionForViewer(context.Background(), 1, 6, "passenger"); !errors.Is(err, dispatchdomain.ErrUnauthorizedSession) {
			t.Fatalf("unrelated passenger err = %v, want ErrUnauthorizedSession", err)
		}
		if _, err := service.SessionForViewer(context.Background(), 1, 10, "driver"); err != nil {
			t.Fatalf("target driver view failed: %v", err)
		}
		if _, err := service.SessionForViewer(context.Background(), 1, 11, "driver"); !errors.Is(err, dispatchdomain.ErrUnauthorizedSession) {
			t.Fatalf("non-target driver err = %v, want ErrUnauthorizedSession", err)
		}
		if _, err := service.SessionForViewer(context.Background(), 1, 0, "passenger"); !errors.Is(err, dispatchdomain.ErrUnauthorizedSession) {
			t.Fatalf("zero actor err = %v, want ErrUnauthorizedSession", err)
		}
	})

	t.Run("closed broadcast filtering", func(t *testing.T) {
		store := &biddingStoreStub{
			session: dispatchdomain.BidSession{
				ID:               3,
				PassengerID:      5,
				Status:           "accepted",
				AcceptedDriverID: &acceptedDriver,
			},
			offers: []dispatchdomain.BidOffer{
				{ID: 1, DriverID: 12, ProposedFareAmount: 1500, Status: "accepted"},
				{ID: 2, DriverID: 13, ProposedFareAmount: 1600, Status: "rejected"},
			},
		}
		service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

		if _, err := service.SessionForViewer(context.Background(), 3, 12, "driver"); err != nil {
			t.Fatalf("accepted driver view failed: %v", err)
		}
		driverView, err := service.SessionForViewer(context.Background(), 3, 13, "driver")
		if err != nil {
			t.Fatalf("participating bidder view failed: %v", err)
		}
		if len(driverView.Offers) != 1 || driverView.Offers[0].DriverID != 13 {
			t.Fatalf("driver view offers = %+v, want only driver 13", driverView.Offers)
		}
		if _, err := service.SessionForViewer(context.Background(), 3, 14, "driver"); !errors.Is(err, dispatchdomain.ErrUnauthorizedSession) {
			t.Fatalf("unrelated driver err = %v, want ErrUnauthorizedSession", err)
		}
		passengerView, err := service.SessionForViewer(context.Background(), 3, 5, "passenger")
		if err != nil {
			t.Fatalf("passenger view failed: %v", err)
		}
		if len(passengerView.Offers) != 2 {
			t.Fatalf("passenger view offers = %+v, want all 2 offers", passengerView.Offers)
		}
	})

	t.Run("offers ownership", func(t *testing.T) {
		store := &biddingStoreStub{
			session: dispatchdomain.BidSession{ID: 7, PassengerID: 5, Status: "open"},
			offers:  []dispatchdomain.BidOffer{{ID: 1, DriverID: 12}},
		}
		service := dispatchapplication.NewService(dispatchapplication.Dependencies{Store: store})

		if _, err := service.OffersForViewer(context.Background(), 7, 12); !errors.Is(err, dispatchdomain.ErrUnauthorizedSession) {
			t.Fatalf("non-owner OffersForViewer err = %v, want ErrUnauthorizedSession", err)
		}
		offers, err := service.OffersForViewer(context.Background(), 7, 5)
		if err != nil || len(offers) != 1 {
			t.Fatalf("owner OffersForViewer = (%+v, %v), want 1 offer", offers, err)
		}
	})
}

func TestCreateSessionRejectsOverlongTextBeforeAnyRouteLookup(t *testing.T) {
	cases := map[string]dispatchdomain.BidSession{
		"pickup name":  {PickupName: strings.Repeat("p", dispatchdomain.MaxPlaceNameRunes+1)},
		"dropoff name": {DropoffName: strings.Repeat("d", dispatchdomain.MaxPlaceNameRunes+1)},
		"note":         {PassengerNote: strings.Repeat("ñ", dispatchdomain.MaxPassengerNoteRunes+1)},
	}
	for name, session := range cases {
		t.Run(name, func(t *testing.T) {
			store := &biddingStoreStub{}
			routeLookups := 0
			service := dispatchapplication.NewService(dispatchapplication.Dependencies{
				Store: store,
				ResolveRoute: func(context.Context, float64, float64, float64, float64, float64, float64) (dispatchapplication.RouteMetrics, error) {
					routeLookups++
					return dispatchapplication.RouteMetrics{DistanceKm: 4, DurationMinutes: 20}, nil
				},
				CalculateFare: func(dispatchapplication.FareQuery) int64 { return 4000 },
			})
			session.PassengerID = 101
			session.PickupLatitude, session.PickupLongitude = 14.5, 121.0
			session.DropoffLatitude, session.DropoffLongitude = 14.6, 121.1

			_, err := service.CreateSession(context.Background(), session)

			if !errors.Is(err, dispatchdomain.ErrRequestTextTooLong) {
				t.Fatalf("CreateSession() error = %v, want ErrRequestTextTooLong", err)
			}
			if routeLookups != 0 || store.session.ID != 0 {
				t.Fatalf("route lookups = %d, stored session = %d; want neither", routeLookups, store.session.ID)
			}
		})
	}
}

func TestRequestTextLimitsCountCharactersNotBytes(t *testing.T) {
	note := strings.Repeat("ñ", dispatchdomain.MaxPassengerNoteRunes)
	if err := dispatchdomain.ValidateRequestText("Pickup", "Drop-off", note); err != nil {
		t.Fatalf("note at the limit was rejected: %v", err)
	}
}
