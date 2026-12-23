package http

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/go-chi/chi/v5"
)

type tripReaderStub struct {
	views   []domain.TripView
	bidView domain.BidSessionView
	now     time.Time
	limit   int
	query   domain.ListQuery
}

func (stub *tripReaderStub) Trips(_ context.Context, view domain.TripView, rideID int, query domain.ListQuery, limit int) ([]domain.Trip, error) {
	stub.views = append(stub.views, view)
	stub.query = query
	stub.limit = limit
	if rideID == 404 {
		return nil, nil
	}
	return []domain.Trip{{
		ID:          7,
		Reference:   "701671386422853",
		Status:      "cancelled",
		Fare:        8500,
		Pickup:      domain.TripPlace{Name: "Market", Point: &domain.Coordinate{Latitude: 7.8, Longitude: 123.4}},
		RequestedAt: time.Date(2026, 12, 15, 1, 0, 0, 0, time.UTC),
		Passenger:   domain.TripParty{ID: 4, Name: "Althea"},
		Cancellation: &domain.TripCancellation{
			Reason:         "driver_no_show",
			Responsibility: "pending_review",
			CancelledBy:    "passenger",
		},
	}}, nil
}

func (stub *tripReaderStub) TripEvents(context.Context, int) ([]domain.TripEvent, error) {
	return []domain.TripEvent{{ID: 1, Type: "ride.cancelled", ToStatus: "cancelled", ActorRole: "passenger"}}, nil
}

func (stub *tripReaderStub) BidSessions(_ context.Context, view domain.BidSessionView, query domain.ListQuery, now time.Time, _ int) ([]domain.BidSession, error) {
	stub.bidView = view
	stub.query = query
	stub.now = now
	return []domain.BidSession{{
		ID:          3,
		Status:      "open",
		OfferedFare: 6000,
		Passenger:   domain.TripParty{ID: 4},
		Offers:      []domain.BidOffer{{ID: 9, DriverName: "Brandon", Fare: 6500, Status: "pending"}},
	}}, nil
}

func TestTripAndBiddingEndpoints(t *testing.T) {
	now := time.Date(2026, 12, 15, 4, 0, 0, 0, time.UTC)
	stub := &tripReaderStub{}
	handler := NewHandler(Services{Trips: adminapp.NewTripService(stub).WithClock(func() time.Time { return now })})
	router := chi.NewRouter()
	router.Get("/trips", handler.Trips)
	router.Get("/trips/{id}", handler.Trip)
	router.Get("/bid-sessions", handler.BidSessions)
	get := func(path string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, httptest.NewRequest(http.MethodGet, path, nil))
		return recorder
	}

	list := get("/trips?view=cancelled")
	if list.Code != http.StatusOK ||
		!strings.Contains(list.Body.String(), `"responsibility":"pending_review"`) ||
		!strings.Contains(list.Body.String(), `"point":{"latitude":7.8,"longitude":123.4}`) ||
		!strings.Contains(list.Body.String(), `"driver":null`) ||
		stub.views[0] != domain.TripViewCancelled || stub.limit != adminapp.TripListLimit+1 {
		t.Fatalf("list = %d %s", list.Code, list.Body.String())
	}
	if code := get("/trips?view=weird").Code; code != http.StatusBadRequest {
		t.Fatalf("bad view = %d", code)
	}
	pendingReview := get("/trips?view=pending_review")
	if pendingReview.Code != http.StatusOK || stub.views[len(stub.views)-1] != domain.TripViewPendingReview {
		t.Fatalf("pending_review = %d %s", pendingReview.Code, pendingReview.Body.String())
	}
	detail := get("/trips/7")
	if detail.Code != http.StatusOK || !strings.Contains(detail.Body.String(), `"events":[{"id":1,"type":"ride.cancelled"`) {
		t.Fatalf("detail = %d %s", detail.Code, detail.Body.String())
	}
	if code := get("/trips/404").Code; code != http.StatusNotFound {
		t.Fatalf("missing = %d", code)
	}
	bids := get("/bid-sessions?view=open")
	if bids.Code != http.StatusOK || stub.bidView != domain.BidSessionViewOpen || !stub.now.Equal(now) ||
		!strings.Contains(bids.Body.String(), `"offers":[{"id":9,"driver_id":0,"driver_name":"Brandon"`) {
		t.Fatalf("bids = %d %s", bids.Code, bids.Body.String())
	}
}

func TestBidSessionListPassesSearchAndCursor(t *testing.T) {
	stub := &tripReaderStub{}
	handler := NewHandler(Services{Trips: adminapp.NewTripService(stub)})
	cursor := domain.ListCursor{At: time.Date(2026, 12, 15, 0, 0, 0, 0, time.UTC), ID: 90}.String()
	recorder := httptest.NewRecorder()
	handler.BidSessions(recorder, httptest.NewRequest(http.MethodGet, "/bid-sessions?view=all&q=market&cursor="+cursor, nil))
	if recorder.Code != http.StatusOK || !strings.Contains(recorder.Body.String(), `"next_cursor":""`) {
		t.Fatalf("list = %d %s", recorder.Code, recorder.Body.String())
	}
	if stub.query.Search != "market" || stub.query.After == nil || stub.query.After.ID != 90 {
		t.Fatalf("query = %+v", stub.query)
	}

	recorder = httptest.NewRecorder()
	handler.BidSessions(recorder, httptest.NewRequest(http.MethodGet, "/bid-sessions?cursor=nope", nil))
	if recorder.Code != http.StatusBadRequest {
		t.Fatalf("invalid cursor = %d", recorder.Code)
	}
}

func TestTripListPassesSearchAndCursorAndKeepsView(t *testing.T) {
	stub := &tripReaderStub{}
	handler := NewHandler(Services{Trips: adminapp.NewTripService(stub)})
	cursor := domain.ListCursor{At: time.Date(2026, 12, 15, 0, 0, 0, 0, time.UTC), ID: 90}.String()
	recorder := httptest.NewRecorder()
	handler.Trips(recorder, httptest.NewRequest(http.MethodGet, "/trips?view=cancelled&q=7016&cursor="+cursor, nil))
	if recorder.Code != http.StatusOK {
		t.Fatalf("status = %d, body = %s", recorder.Code, recorder.Body.String())
	}
	if stub.query.Search != "7016" || stub.query.After == nil || stub.query.After.ID != 90 {
		t.Fatalf("query = %+v", stub.query)
	}
	var body struct {
		View       string `json:"view"`
		HasMore    bool   `json:"has_more"`
		NextCursor string `json:"next_cursor"`
	}
	if err := json.Unmarshal(recorder.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if body.View != "cancelled" || body.HasMore || body.NextCursor != "" {
		t.Fatalf("body = %+v", body)
	}
}
