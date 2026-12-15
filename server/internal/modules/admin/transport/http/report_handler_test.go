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

type reportStoreStub struct {
	window domain.ReportWindow
	until  time.Time
}

func (stub *reportStoreStub) TripsByDay(_ context.Context, window domain.ReportWindow) ([]domain.TripDayRow, error) {
	stub.window = window
	return []domain.TripDayRow{{Day: time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC), Requested: 5, Completed: 3, Cancelled: 2, DistanceKm: 12.345, CompletedFares: 9000}}, nil
}

func (stub *reportStoreStub) RevenueByDay(context.Context, domain.ReportWindow) ([]domain.RevenueDayRow, error) {
	return nil, nil
}

func (stub *reportStoreStub) DriverPerformance(context.Context, domain.ReportWindow, int) ([]domain.DriverPerformanceRow, error) {
	return []domain.DriverPerformanceRow{{DriverID: 3, Rating: 4.666666, Ratings: 3}}, nil
}

func (stub *reportStoreStub) RiderCohorts(context.Context, domain.ReportWindow) ([]domain.RiderCohortRow, error) {
	return nil, nil
}

func (stub *reportStoreStub) Cancellations(context.Context, domain.ReportWindow) ([]domain.CancellationRow, error) {
	return nil, nil
}

func (stub *reportStoreStub) PeakHours(context.Context, domain.ReportWindow) ([]domain.PeakHourRow, error) {
	return []domain.PeakHourRow{{Hour: 8, Requested: 4, AverageFare: 2919.6}}, nil
}

func (stub *reportStoreStub) DocumentExpiry(_ context.Context, until time.Time) ([]domain.DocumentExpiryRow, error) {
	stub.until = until
	return []domain.DocumentExpiryRow{{Month: time.Date(2027, 1, 1, 0, 0, 0, 0, time.UTC), DocumentType: "driver_license", Documents: 2}}, nil
}

func TestReportEndpoint(t *testing.T) {
	stub := &reportStoreStub{}
	manila := time.FixedZone("Asia/Manila", 8*60*60)
	service := adminapp.NewReportService(stub, manila).WithClock(func() time.Time {
		return time.Date(2026, time.December, 15, 4, 0, 0, 0, time.UTC)
	})
	handler := NewHandler(Services{Reports: service})
	manager := security.NewTokenManager("admin-report-handler-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	router := chi.NewRouter()
	router.Use(middleware.RequireAuth(manager))
	router.Get("/reports/{report}", handler.Report)
	get := func(path string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(http.MethodGet, path, nil)
		request.Header.Set("Authorization", "Bearer "+token)
		router.ServeHTTP(recorder, request)
		return recorder
	}

	trips := get("/reports/trips?range=last-7-days")
	body := trips.Body.String()
	if trips.Code != http.StatusOK ||
		!strings.Contains(body, `"from":"2026-12-09T00:00:00+08:00"`) ||
		!strings.Contains(body, `"timezone":"Asia/Manila"`) ||
		!strings.Contains(body, `"day":"2026-12-14"`) ||
		!strings.Contains(body, `"distance_km":12.3`) {
		t.Fatalf("trips = %d %s", trips.Code, body)
	}
	if stub.window.Range != domain.ReportRangeLast7Days {
		t.Fatalf("window = %+v", stub.window)
	}
	if body := get("/reports/drivers").Body.String(); !strings.Contains(body, `"rating":4.67`) || !strings.Contains(body, `"range":"last-30-days"`) {
		t.Fatalf("drivers = %s", body)
	}
	if body := get("/reports/peak-hours?range=today").Body.String(); !strings.Contains(body, `"average_fare":2920`) {
		t.Fatalf("peak hours = %s", body)
	}
	if body := get("/reports/document-expiry").Body.String(); !strings.Contains(body, `"month":"2027-01-01","document_type":"driver_license"`) &&
		!strings.Contains(body, `"document_type":"driver_license","documents":2,"month":"2027-01-01"`) {
		t.Fatalf("document expiry = %s", body)
	}
	if stub.until.Format(time.DateOnly) != "2027-06-01" {
		t.Fatalf("expiry until = %s", stub.until)
	}
	if code := get("/reports/secrets").Code; code != http.StatusNotFound {
		t.Fatalf("unknown report = %d", code)
	}
	if code := get("/reports/trips?range=forever").Code; code != http.StatusBadRequest {
		t.Fatalf("bad range = %d", code)
	}
}
