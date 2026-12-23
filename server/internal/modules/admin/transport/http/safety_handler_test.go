package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type safetyStoreStub struct {
	cancellations map[int]string
	reports       map[int]string
	resolved      map[int64]string
	adminID       int
}

func (stub *safetyStoreStub) ReviewCancellation(_ context.Context, rideID, adminID int, responsibility, note string) error {
	switch rideID {
	case 404:
		return domain.ErrTripNotFound
	case 409:
		return domain.ErrTripNotCancelled
	}
	stub.cancellations[rideID] = responsibility + ":" + note
	stub.adminID = adminID
	return nil
}

func (stub *safetyStoreStub) SafetyReports(context.Context, domain.ListQuery, int) ([]domain.SafetyReport, error) {
	return []domain.SafetyReport{{ID: 1, Category: "unsafe_driving", Severity: "high", Status: "submitted"}}, nil
}

func (stub *safetyStoreStub) ReviewSafetyReport(_ context.Context, reportID, _ int, status, note string, _ time.Time) error {
	if reportID == 404 {
		return domain.ErrSafetyReportNotFound
	}
	stub.reports[reportID] = status + ":" + note
	return nil
}

func (stub *safetyStoreStub) EmergencyStops(context.Context, domain.ListQuery, int) ([]domain.EmergencyStop, error) {
	return []domain.EmergencyStop{
		{ID: 5, Reason: "medical_emergency", Pickup: domain.TripPlace{Name: "Market"}},
		{ID: 6, Reason: "road_hazard"},
	}, nil
}

func (stub *safetyStoreStub) ResolveEmergencyStop(_ context.Context, eventID int64, _ int, summary string, _ time.Time) error {
	if _, done := stub.resolved[eventID]; done {
		return domain.ErrEmergencyAlreadyResolved
	}
	stub.resolved[eventID] = summary
	return nil
}

func TestSafetyEndpoints(t *testing.T) {
	stub := &safetyStoreStub{cancellations: map[int]string{}, reports: map[int]string{}, resolved: map[int64]string{}}
	handler := NewHandler(Services{Safety: adminapp.NewSafetyService(stub)})
	manager := security.NewTokenManager("admin-safety-handler-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	router := chi.NewRouter()
	router.Use(middleware.RequireAuth(manager))
	router.Post("/trips/{id}/cancellation-review", handler.ReviewCancellation)
	router.Get("/safety-reports", handler.SafetyReports)
	router.Post("/safety-reports/{id}/review", handler.ReviewSafetyReport)
	router.Get("/emergencies", handler.EmergencyStops)
	router.Post("/emergencies/{id}/resolve", handler.ResolveEmergencyStop)
	send := func(method, path, body string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(method, path, strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		router.ServeHTTP(recorder, request)
		return recorder
	}

	for _, test := range []struct {
		path, body string
		status     int
	}{
		{"/trips/7/cancellation-review", `{"responsibility":"pending_review","note":"x"}`, http.StatusUnprocessableEntity},
		{"/trips/7/cancellation-review", `{"responsibility":"driver_fault","note":"  "}`, http.StatusUnprocessableEntity},
		{"/trips/404/cancellation-review", `{"responsibility":"driver_fault","note":"Checked GPS"}`, http.StatusNotFound},
		{"/trips/409/cancellation-review", `{"responsibility":"driver_fault","note":"Checked GPS"}`, http.StatusConflict},
		{"/trips/7/cancellation-review", `{"responsibility":" Driver_Fault ","note":" Checked GPS "}`, http.StatusNoContent},
		{"/safety-reports/1/review", `{"status":"submitted","note":"x"}`, http.StatusUnprocessableEntity},
		{"/safety-reports/404/review", `{"status":"resolved","note":"Called both"}`, http.StatusNotFound},
		{"/safety-reports/1/review", `{"status":"resolved","note":"Called both"}`, http.StatusNoContent},
		{"/emergencies/5/resolve", `{"summary":""}`, http.StatusUnprocessableEntity},
		{"/emergencies/5/resolve", `{"summary":"Rider safe at clinic"}`, http.StatusNoContent},
		{"/emergencies/5/resolve", `{"summary":"Again"}`, http.StatusConflict},
		{"/emergencies/abc/resolve", `{"summary":"x"}`, http.StatusBadRequest},
	} {
		if got := send(http.MethodPost, test.path, test.body).Code; got != test.status {
			t.Fatalf("%s %s = %d, want %d", test.path, test.body, got, test.status)
		}
	}
	if stub.cancellations[7] != "driver_fault:Checked GPS" || stub.adminID != 9 {
		t.Fatalf("cancellation = %+v by %d", stub.cancellations, stub.adminID)
	}
	if stub.reports[1] != "resolved:Called both" || stub.resolved[5] != "Rider safe at clinic" {
		t.Fatalf("reports %+v resolved %+v", stub.reports, stub.resolved)
	}
	emergencies := send(http.MethodGet, "/emergencies", "")
	if !strings.Contains(emergencies.Body.String(), `"id":5,"ride_id":0,"reference":"","reason":"medical_emergency","details":"","from_status":"","critical":true`) ||
		!strings.Contains(emergencies.Body.String(), `"reason":"road_hazard","details":"","from_status":"","critical":false`) {
		t.Fatalf("emergencies = %s", emergencies.Body.String())
	}
	if reports := send(http.MethodGet, "/safety-reports", ""); !strings.Contains(reports.Body.String(), `"category":"unsafe_driving"`) {
		t.Fatalf("reports = %s", reports.Body.String())
	}
}
