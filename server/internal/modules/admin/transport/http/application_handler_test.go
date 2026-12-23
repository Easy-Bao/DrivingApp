package http

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/go-chi/chi/v5"
)

type applicationReaderStub struct {
	lastDriverID *int
}

func (stub *applicationReaderStub) DriverApplications(_ context.Context, driverID *int, _ int) ([]domain.DriverApplication, error) {
	stub.lastDriverID = driverID
	if driverID != nil && *driverID != 32 {
		return nil, nil
	}
	expires := time.Date(2029, 8, 15, 0, 0, 0, 0, time.UTC)
	return []domain.DriverApplication{{
		DriverID:    32,
		Name:        "Xyrel",
		Email:       "driver@example.test",
		VehicleType: "Tricycle",
		AppliedAt:   time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC),
		Documents: []domain.ApplicationDocument{
			{ID: 1, Type: "driver_license", Status: "approved", ExpiresOn: &expires},
			{ID: 2, Type: "vehicle_registration", Status: "pending"},
			{ID: 3, Type: "vehicle_photo", Status: "pending"},
			{ID: 4, Type: "face_photo", Status: "pending"},
		},
	}}, nil
}

func TestDriverApplicationEndpoints(t *testing.T) {
	stub := &applicationReaderStub{}
	handler := NewHandler(Services{Applications: adminapp.NewApplicationService(stub)})
	router := chi.NewRouter()
	router.Get("/applications", handler.DriverApplications)
	router.Get("/applications/{id}", handler.DriverApplication)

	list := httptest.NewRecorder()
	router.ServeHTTP(list, httptest.NewRequest(http.MethodGet, "/applications", nil))
	var listBody struct {
		Items []struct {
			Status    string `json:"status"`
			Documents []struct {
				ExpiresOn *string `json:"expires_on"`
			} `json:"documents"`
		} `json:"items"`
	}
	if err := json.Unmarshal(list.Body.Bytes(), &listBody); err != nil || list.Code != http.StatusOK {
		t.Fatalf("list = %d %s", list.Code, list.Body.String())
	}
	if len(listBody.Items) != 1 || listBody.Items[0].Status != "pending_review" ||
		*listBody.Items[0].Documents[0].ExpiresOn != "2029-08-15" || listBody.Items[0].Documents[1].ExpiresOn != nil {
		t.Fatalf("list body = %s", list.Body.String())
	}

	one := httptest.NewRecorder()
	router.ServeHTTP(one, httptest.NewRequest(http.MethodGet, "/applications/32", nil))
	if one.Code != http.StatusOK || stub.lastDriverID == nil || *stub.lastDriverID != 32 {
		t.Fatalf("detail = %d", one.Code)
	}
	missing := httptest.NewRecorder()
	router.ServeHTTP(missing, httptest.NewRequest(http.MethodGet, "/applications/99", nil))
	if missing.Code != http.StatusNotFound {
		t.Fatalf("missing = %d", missing.Code)
	}
	bad := httptest.NewRecorder()
	router.ServeHTTP(bad, httptest.NewRequest(http.MethodGet, "/applications/abc", nil))
	if bad.Code != http.StatusBadRequest {
		t.Fatalf("bad id = %d", bad.Code)
	}
}
