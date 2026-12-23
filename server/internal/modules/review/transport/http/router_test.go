package http_test

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/review/domain"
	reviewhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/transport/http"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type reviewRepositoryStub struct {
	ride   domain.ReviewableRide
	review domain.Review
}

func (repository reviewRepositoryStub) ReviewableRide(context.Context, int) (domain.ReviewableRide, error) {
	return repository.ride, nil
}

func (repository reviewRepositoryStub) DriverReviewForRide(
	_ context.Context,
	rideID, passengerID int,
) (domain.Review, error) {
	if repository.review.ID == 0 || repository.review.RideID != rideID ||
		repository.review.PassengerID != passengerID {
		return domain.Review{}, domain.ErrReviewNotFound
	}
	return repository.review, nil
}

func (reviewRepositoryStub) DriverReviews(context.Context, int, domain.ReviewQuery) ([]domain.Review, error) {
	return []domain.Review{{
		ID: 21, RideID: 7, DriverID: 9, PassengerID: 4,
		PassengerName: "Ada Passenger", Rating: 5,
		Comment: "Great trip", CreatedAt: "2026-10-12T14:00:00Z",
	}}, nil
}

func (reviewRepositoryStub) DriverSummary(_ context.Context, driverID int) (domain.DriverSummary, error) {
	if driverID != 9 {
		return domain.DriverSummary{}, domain.ErrDriverNotFound
	}
	return domain.DriverSummary{
		DriverID: 9, IsVerified: true, AverageRating: 4.5, RatingCount: 2, CompletedRides: 7,
		DrivingSince: time.Date(2026, time.March, 4, 22, 30, 0, 0, time.UTC),
	}, nil
}

func (reviewRepositoryStub) CreateReview(_ context.Context, review domain.Review) (domain.Review, error) {
	review.ID = 21
	review.PassengerName = "Ada Passenger"
	review.CreatedAt = "2026-10-12T14:00:00Z"
	return review, nil
}

func (reviewRepositoryStub) CreatePassengerReview(
	_ context.Context,
	review domain.PassengerReview,
) (domain.PassengerReview, error) {
	review.ID = 22
	review.CreatedAt = "2026-10-12T14:00:00Z"
	return review, nil
}

var _ application.ReviewRepository = reviewRepositoryStub{}

func TestReviewRoutesKeepPathsRolesAndResponseShapes(t *testing.T) {
	driverID := 9
	repository := reviewRepositoryStub{
		ride: domain.ReviewableRide{Status: "completed", PassengerID: 4, DriverID: &driverID},
		review: domain.Review{
			ID: 21, RideID: 7, DriverID: 9, PassengerID: 4,
			PassengerName: "Ada Passenger", Rating: 5,
			Comment: "Great trip", CreatedAt: "2026-10-12T14:00:00Z",
		},
	}
	verifier := security.NewTokenManager("review-route-test-secret")
	passengerToken, err := verifier.IssueWithRole("4", security.RolePassenger)
	if err != nil {
		t.Fatalf("issue passenger token: %v", err)
	}
	driverToken, err := verifier.IssueWithRole("9", security.RoleDriver)
	if err != nil {
		t.Fatalf("issue driver token: %v", err)
	}

	mux := chi.NewRouter()
	reviewhttp.NewRouter(reviewhttp.Dependencies{
		Service:  application.NewService(repository),
		Verifier: verifier,
	}).RegisterRoutes(mux)

	request := httptest.NewRequest(
		http.MethodPost,
		api.V1Prefix+"/drivers/9/reviews",
		strings.NewReader(`{"ride_id":7,"rating":5,"comment":"Great trip"}`),
	)
	request.Header.Set("Authorization", "Bearer "+passengerToken)
	response := httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusCreated {
		t.Fatalf("driver review status = %d, body = %s", response.Code, response.Body.String())
	}
	var driverReview map[string]any
	if err := json.NewDecoder(response.Body).Decode(&driverReview); err != nil {
		t.Fatalf("decode driver review: %v", err)
	}
	if driverReview["id"] != float64(21) || driverReview["ride_id"] != float64(7) ||
		driverReview["driver_id"] != float64(9) || driverReview["passenger_id"] != float64(4) ||
		driverReview["passenger_name"] != "Ada Passenger" {
		t.Fatalf("unexpected driver review response: %#v", driverReview)
	}

	request = httptest.NewRequest(http.MethodGet, api.V1Prefix+"/rides/7/my-review", nil)
	request.Header.Set("Authorization", "Bearer "+passengerToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("my ride review status = %d, body = %s", response.Code, response.Body.String())
	}

	request = httptest.NewRequest(http.MethodGet, api.V1Prefix+"/rides/7/my-review", nil)
	request.Header.Set("Authorization", "Bearer "+driverToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusForbidden {
		t.Fatalf("driver my-review status = %d, body = %s", response.Code, response.Body.String())
	}

	request = httptest.NewRequest(http.MethodGet, api.V1Prefix+"/drivers/9/reviews", nil)
	request.Header.Set("Authorization", "Bearer "+passengerToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("driver reviews status = %d, body = %s", response.Code, response.Body.String())
	}
	var reviews []map[string]any
	if err := json.NewDecoder(response.Body).Decode(&reviews); err != nil {
		t.Fatalf("decode driver reviews: %v", err)
	}
	if len(reviews) != 1 || reviews[0]["id"] != float64(21) {
		t.Fatalf("unexpected driver reviews response: %#v", reviews)
	}

	request = httptest.NewRequest(http.MethodGet, api.V1Prefix+"/drivers/9/reviews?cursor=", nil)
	request.Header.Set("Authorization", "Bearer "+passengerToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	var cursorPage struct {
		Items      []map[string]any `json:"items"`
		HasMore    bool             `json:"has_more"`
		NextCursor *string          `json:"next_cursor"`
	}
	if err := json.Unmarshal(response.Body.Bytes(), &cursorPage); err != nil {
		t.Fatal(err)
	}
	if response.Code != http.StatusOK || len(cursorPage.Items) != 1 || cursorPage.HasMore || cursorPage.NextCursor == nil || *cursorPage.NextCursor != "" {
		t.Fatalf("cursor page=%+v code=%d", cursorPage, response.Code)
	}
	request = httptest.NewRequest(http.MethodGet, api.V1Prefix+"/drivers/9/reviews?cursor=invalid", nil)
	request.Header.Set("Authorization", "Bearer "+passengerToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusBadRequest {
		t.Fatalf("invalid cursor status=%d", response.Code)
	}
	request = httptest.NewRequest(http.MethodGet, api.V1Prefix+"/drivers/0/reviews", nil)
	request.Header.Set("Authorization", "Bearer "+passengerToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusBadRequest {
		t.Fatalf("non-positive driver id status=%d", response.Code)
	}

	request = httptest.NewRequest(
		http.MethodPost,
		api.V1Prefix+"/passengers/4/reviews",
		strings.NewReader(`{"ride_id":7,"rating":4,"comment":"Friendly passenger"}`),
	)
	request.Header.Set("Authorization", "Bearer "+driverToken)
	response = httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusCreated {
		t.Fatalf("passenger review status = %d, body = %s", response.Code, response.Body.String())
	}
	var passengerReview map[string]any
	if err := json.NewDecoder(response.Body).Decode(&passengerReview); err != nil {
		t.Fatalf("decode passenger review: %v", err)
	}
	if passengerReview["id"] != float64(22) || passengerReview["ride_id"] != float64(7) ||
		passengerReview["driver_id"] != float64(9) || passengerReview["passenger_id"] != float64(4) {
		t.Fatalf("unexpected passenger review response: %#v", passengerReview)
	}
}

func TestDriverCannotSubmitPassengerReview(t *testing.T) {
	driverID := 9
	verifier := security.NewTokenManager("review-route-test-secret")
	driverToken, err := verifier.IssueWithRole("9", security.RoleDriver)
	if err != nil {
		t.Fatalf("issue driver token: %v", err)
	}
	mux := chi.NewRouter()
	reviewhttp.NewRouter(reviewhttp.Dependencies{
		Service:  application.NewService(reviewRepositoryStub{ride: domain.ReviewableRide{Status: "completed", DriverID: &driverID}}),
		Verifier: verifier,
	}).RegisterRoutes(mux)
	request := httptest.NewRequest(
		http.MethodPost,
		api.V1Prefix+"/drivers/9/reviews",
		strings.NewReader(`{"ride_id":7,"rating":5}`),
	)
	request.Header.Set("Authorization", "Bearer "+driverToken)
	response := httptest.NewRecorder()
	mux.ServeHTTP(response, request)
	if response.Code != http.StatusForbidden {
		t.Fatalf("wrong-role status = %d, want %d", response.Code, http.StatusForbidden)
	}
}

func TestDriverSummaryIsPublicToPassengersOnly(t *testing.T) {
	verifier := security.NewTokenManager("review-route-test-secret")
	mux := chi.NewRouter()
	reviewhttp.NewRouter(reviewhttp.Dependencies{
		Service:  application.NewService(reviewRepositoryStub{}),
		Verifier: verifier,
	}).RegisterRoutes(mux)
	get := func(path, role string) *httptest.ResponseRecorder {
		t.Helper()
		request := httptest.NewRequest(http.MethodGet, api.V1Prefix+path, nil)
		if role != "" {
			token, err := verifier.IssueWithRole("4", role)
			if err != nil {
				t.Fatalf("issue token: %v", err)
			}
			request.Header.Set("Authorization", "Bearer "+token)
		}
		response := httptest.NewRecorder()
		mux.ServeHTTP(response, request)
		return response
	}

	response := get("/drivers/9/summary", security.RolePassenger)
	want := `{"driver_id":9,"is_verified":true,"average_rating":4.5,"rating_count":2,"completed_rides":7,"driving_since":"2026-03-04"}`
	if response.Code != http.StatusOK || strings.TrimSpace(response.Body.String()) != want {
		t.Fatalf("summary = %d %s, want %s", response.Code, response.Body.String(), want)
	}
	for _, test := range []struct {
		path, role string
		status     int
	}{
		{"/drivers/8/summary", security.RolePassenger, http.StatusNotFound},
		{"/drivers/x/summary", security.RolePassenger, http.StatusBadRequest},
		{"/drivers/9/summary", security.RoleDriver, http.StatusForbidden},
		{"/drivers/9/summary", "", http.StatusUnauthorized},
	} {
		if got := get(test.path, test.role).Code; got != test.status {
			t.Errorf("%s as %q = %d, want %d", test.path, test.role, got, test.status)
		}
	}
}
