package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubTripReader struct {
	trips       []domain.Trip
	events      []domain.TripEvent
	sessions    []domain.BidSession
	tripsErr    error
	eventsErr   error
	sessionsErr error

	tripsCalls  int
	eventsCalls int
	gotView     domain.TripView
	gotRideID   int
	gotLimit    int
	gotBidView  domain.BidSessionView
	gotNow      time.Time
}

func (stub *stubTripReader) Trips(
	_ context.Context,
	view domain.TripView,
	rideID int,
	_ domain.ListQuery,
	limit int,
) ([]domain.Trip, error) {
	stub.tripsCalls++
	stub.gotView = view
	stub.gotRideID = rideID
	stub.gotLimit = limit
	if stub.tripsErr != nil {
		return nil, stub.tripsErr
	}
	return stub.trips, nil
}

func (stub *stubTripReader) TripEvents(_ context.Context, rideID int) ([]domain.TripEvent, error) {
	stub.eventsCalls++
	stub.gotRideID = rideID
	if stub.eventsErr != nil {
		return nil, stub.eventsErr
	}
	return stub.events, nil
}

func (stub *stubTripReader) BidSessions(
	_ context.Context,
	view domain.BidSessionView,
	_ domain.ListQuery,
	now time.Time,
	limit int,
) ([]domain.BidSession, error) {
	stub.gotBidView = view
	stub.gotNow = now
	stub.gotLimit = limit
	if stub.sessionsErr != nil {
		return nil, stub.sessionsErr
	}
	return stub.sessions, nil
}

func TestTripServiceNilGuards(t *testing.T) {
	t.Parallel()

	services := []*adminapp.TripService{nil, adminapp.NewTripService(nil)}
	for i, service := range services {
		if _, err := service.Trips(t.Context(), domain.TripViewAll, domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: Trips() error = nil, want error", i)
		}
		if _, err := service.Trip(t.Context(), 1); err == nil {
			t.Fatalf("case %d: Trip() error = nil, want error", i)
		}
		if _, err := service.BidSessions(t.Context(), domain.BidSessionViewAll, domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: BidSessions() error = nil, want error", i)
		}
	}
}

func TestTripServiceTripsAndDetail(t *testing.T) {
	t.Parallel()

	t.Run("paginates trips with RequestedAt cursor", func(t *testing.T) {
		t.Parallel()

		base := time.Date(2026, 9, 2, 10, 0, 0, 0, time.UTC)
		rows := make([]domain.Trip, adminapp.TripListLimit+1)
		for i := range rows {
			rows[i] = domain.Trip{ID: 300 - i, RequestedAt: base.Add(-time.Duration(i) * time.Minute)}
		}
		reader := &stubTripReader{trips: rows}
		page, err := adminapp.NewTripService(reader).Trips(t.Context(), domain.TripViewCancelled, domain.ListQuery{})
		if err != nil {
			t.Fatalf("Trips() error = %v", err)
		}
		if reader.gotView != domain.TripViewCancelled || reader.gotRideID != 0 || reader.gotLimit != adminapp.TripListLimit+1 {
			t.Fatalf("reader args = (%q, %d, %d)", reader.gotView, reader.gotRideID, reader.gotLimit)
		}
		if len(page.Items) != adminapp.TripListLimit || !page.HasMore() {
			t.Fatalf("Trips() = (%d items, next=%q)", len(page.Items), page.NextCursor)
		}
	})

	t.Run("loads detail and handles missing trip or event read errors", func(t *testing.T) {
		t.Parallel()

		reader := &stubTripReader{}
		service := adminapp.NewTripService(reader)
		if _, err := service.Trip(t.Context(), 0); !errors.Is(err, domain.ErrTripNotFound) {
			t.Fatalf("Trip(0) error = %v, want ErrTripNotFound", err)
		}
		if reader.tripsCalls != 0 {
			t.Fatalf("reader.Trips called %d times for rideID=0, want 0", reader.tripsCalls)
		}
		if _, err := service.Trip(t.Context(), 99); !errors.Is(err, domain.ErrTripNotFound) {
			t.Fatalf("Trip(99) empty error = %v, want ErrTripNotFound", err)
		}
		if reader.eventsCalls != 0 {
			t.Fatalf("reader.TripEvents called %d times when trip missing, want 0", reader.eventsCalls)
		}

		reader.trips = []domain.Trip{{ID: 99, Reference: "TR-99"}}
		reader.events = []domain.TripEvent{{ID: 1, Type: "requested"}}
		detail, err := service.Trip(t.Context(), 99)
		if err != nil {
			t.Fatalf("Trip(99) error = %v", err)
		}
		if detail.ID != 99 || len(detail.Events) != 1 {
			t.Fatalf("Trip(99) = %+v, want ID 99 with 1 event", detail)
		}

		boom := errors.New("events query failed")
		reader.eventsErr = boom
		if _, err := service.Trip(t.Context(), 99); !errors.Is(err, boom) {
			t.Fatalf("Trip(99) eventsErr = %v, want %v", err, boom)
		}
	})
}

func TestTripServiceBidSessions(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 9, 2, 11, 30, 0, 0, time.UTC)
	sessions := make([]domain.BidSession, adminapp.TripListLimit+1)
	for i := range sessions {
		sessions[i] = domain.BidSession{ID: len(sessions) - i, CreatedAt: now.Add(-time.Duration(i) * time.Minute)}
	}
	reader := &stubTripReader{sessions: sessions}
	service := adminapp.NewTripService(reader).WithClock(func() time.Time { return now })

	page, err := service.BidSessions(t.Context(), domain.BidSessionViewOpen, domain.ListQuery{})
	if err != nil {
		t.Fatalf("BidSessions() error = %v", err)
	}
	if reader.gotBidView != domain.BidSessionViewOpen || !reader.gotNow.Equal(now) || reader.gotLimit != adminapp.TripListLimit+1 {
		t.Fatalf("reader args = (%q, %v, %d)", reader.gotBidView, reader.gotNow, reader.gotLimit)
	}
	last := sessions[adminapp.TripListLimit-1]
	want := domain.ListCursor{At: last.CreatedAt, ID: int64(last.ID)}.String()
	if len(page.Items) != adminapp.TripListLimit || page.NextCursor != want {
		t.Fatalf("BidSessions() = (%d items, next=%q), want next %q", len(page.Items), page.NextCursor, want)
	}
}
