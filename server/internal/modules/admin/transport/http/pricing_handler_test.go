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

type pricingManagerStub struct {
	current domain.PricingSettings
	adminID int
}

func (stub *pricingManagerStub) Pricing(context.Context) (domain.PricingSettings, error) {
	return stub.current, nil
}

func (stub *pricingManagerStub) UpdatePricing(_ context.Context, update domain.PricingUpdate, adminID int) (domain.PricingSettings, error) {
	stub.current.PricingUpdate = update
	stub.current.Customized = true
	stub.adminID = adminID
	return stub.current, nil
}

func TestPricingEndpoints(t *testing.T) {
	stub := &pricingManagerStub{current: domain.PricingSettings{
		PricingUpdate: domain.PricingUpdate{BaseFare: 2000, BaseDistanceKm: 1, PerKilometer: 300, FareDiscount: 400, CommissionBPS: 1500},
		RatingPricing: domain.RatingPricing{SurgeCap: 2.5},
	}}
	handler := NewHandler(Services{Pricing: adminapp.NewPricingService(stub, domain.OperationalSettings{
		PassengerWait: 5 * time.Minute, BidSessionDuration: 90 * time.Second, ReportingTimezone: "Asia/Manila",
	})})
	manager := security.NewTokenManager("admin-pricing-handler-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	router := chi.NewRouter()
	router.Use(middleware.RequireAuth(manager))
	router.Get("/pricing", handler.Pricing)
	router.Put("/pricing", handler.UpdatePricing)
	send := func(method, body string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(method, "/pricing", strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		router.ServeHTTP(recorder, request)
		return recorder
	}

	current := send(http.MethodGet, "")
	if current.Code != http.StatusOK ||
		!strings.Contains(current.Body.String(), `"base_fare":2000`) ||
		!strings.Contains(current.Body.String(), `"passenger_wait_seconds":300`) ||
		!strings.Contains(current.Body.String(), `"bid_session_seconds":90`) ||
		!strings.Contains(current.Body.String(), `"surge_cap":2.5`) {
		t.Fatalf("get = %d %s", current.Code, current.Body.String())
	}

	valid := `{"base_fare":2500,"base_distance_km":1.5,"per_kilometer":350,"per_minute":0,"airport_surcharge":400,"fare_discount":500,"commission_bps":1200}`
	for _, test := range []struct {
		body   string
		status int
	}{
		{strings.Replace(valid, `"base_fare":2500`, `"base_fare":0`, 1), http.StatusUnprocessableEntity},
		{strings.Replace(valid, `"fare_discount":500`, `"fare_discount":2500`, 1), http.StatusUnprocessableEntity},
		{strings.Replace(valid, `"commission_bps":1200`, `"commission_bps":6000`, 1), http.StatusUnprocessableEntity},
		{strings.Replace(valid, `"base_distance_km":1.5`, `"base_distance_km":-1`, 1), http.StatusUnprocessableEntity},
		{`{"base_fare":"cheap"}`, http.StatusBadRequest},
		{valid, http.StatusOK},
	} {
		if got := send(http.MethodPut, test.body); got.Code != test.status {
			t.Fatalf("%s = %d %s, want %d", test.body, got.Code, got.Body.String(), test.status)
		}
	}
	if stub.adminID != 9 || stub.current.CommissionBPS != 1200 || stub.current.BaseDistanceKm != 1.5 {
		t.Fatalf("saved = %+v by %d", stub.current, stub.adminID)
	}
}
