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
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type userStoreStub struct {
	suspended   map[int]string
	suspendedBy int
	onlineSince time.Time
}

func (stub *userStoreStub) Drivers(_ context.Context, onlineSince time.Time, _ int) ([]domain.ManagedDriver, error) {
	stub.onlineSince = onlineSince
	return []domain.ManagedDriver{{
		ID:            32,
		Name:          "Xyrel",
		WalletBalance: -2500,
		Online:        true,
		Standing:      domain.AccountStanding{Status: "active"},
	}}, nil
}

func (stub *userStoreStub) Riders(context.Context, int) ([]domain.ManagedRider, error) {
	at := time.Date(2026, 12, 15, 0, 0, 0, 0, time.UTC)
	return []domain.ManagedRider{{
		ID:          4,
		SpendAmount: 15000,
		Standing:    domain.AccountStanding{Status: "suspended", SuspensionReason: "Abusive", SuspendedAt: &at},
	}}, nil
}

func (stub *userStoreStub) Suspend(_ context.Context, _ domain.ManagedRole, userID, adminID int, reason string, _ time.Time) error {
	if userID == 404 {
		return domain.ErrUserNotFound
	}
	if _, done := stub.suspended[userID]; done {
		return domain.ErrUserAlreadySuspended
	}
	stub.suspended[userID] = reason
	stub.suspendedBy = adminID
	return nil
}

func (stub *userStoreStub) Reactivate(_ context.Context, _ domain.ManagedRole, userID int) error {
	if _, done := stub.suspended[userID]; !done {
		return domain.ErrUserNotSuspended
	}
	delete(stub.suspended, userID)
	return nil
}

func TestDriverAndRiderListsAndSuspensions(t *testing.T) {
	now := time.Date(2026, 12, 15, 4, 0, 0, 0, time.UTC)
	stub := &userStoreStub{suspended: map[int]string{}}
	handler := NewHandler(Services{Users: adminapp.NewUserService(stub).WithClock(func() time.Time { return now })})
	manager := security.NewTokenManager("admin-users-handler-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	router := chi.NewRouter()
	router.Use(middleware.RequireAuth(manager))
	router.Get("/drivers", handler.Drivers)
	router.Get("/riders", handler.Riders)
	router.Post("/drivers/{id}/suspend", handler.suspend(domain.ManagedDriverRole))
	router.Post("/drivers/{id}/reactivate", handler.reactivate(domain.ManagedDriverRole))

	drivers := httptest.NewRecorder()
	driversRequest := httptest.NewRequest(http.MethodGet, "/drivers", nil)
	driversRequest.Header.Set("Authorization", "Bearer "+token)
	router.ServeHTTP(drivers, driversRequest)
	if !strings.Contains(drivers.Body.String(), `"wallet_balance":-2500`) ||
		!strings.Contains(drivers.Body.String(), `"account_status":"active"`) ||
		!stub.onlineSince.Equal(now.Add(-45*time.Second)) {
		t.Fatalf("drivers = %s", drivers.Body.String())
	}
	riders := httptest.NewRecorder()
	ridersRequest := httptest.NewRequest(http.MethodGet, "/riders", nil)
	ridersRequest.Header.Set("Authorization", "Bearer "+token)
	router.ServeHTTP(riders, ridersRequest)
	var riderBody struct {
		Items []struct {
			SpendAmount      int64  `json:"spend_amount"`
			SuspensionReason string `json:"suspension_reason"`
		} `json:"items"`
	}
	if err := json.Unmarshal(riders.Body.Bytes(), &riderBody); err != nil ||
		riderBody.Items[0].SpendAmount != 15000 || riderBody.Items[0].SuspensionReason != "Abusive" {
		t.Fatalf("riders = %s", riders.Body.String())
	}

	post := func(path, body string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(http.MethodPost, path, strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		router.ServeHTTP(recorder, request)
		return recorder
	}
	if code := post("/drivers/32/suspend", `{"reason":"  "}`).Code; code != http.StatusUnprocessableEntity {
		t.Fatalf("blank reason = %d", code)
	}
	if code := post("/drivers/32/suspend", `{"reason":" Fake documents "}`).Code; code != http.StatusNoContent {
		t.Fatalf("suspend = %d", code)
	}
	if stub.suspended[32] != "Fake documents" || stub.suspendedBy != 9 {
		t.Fatalf("store = %+v by %d", stub.suspended, stub.suspendedBy)
	}
	if code := post("/drivers/32/suspend", `{"reason":"Again"}`).Code; code != http.StatusConflict {
		t.Fatalf("second suspend = %d", code)
	}
	if code := post("/drivers/404/suspend", `{"reason":"Gone"}`).Code; code != http.StatusNotFound {
		t.Fatalf("missing = %d", code)
	}
	if code := post("/drivers/32/reactivate", ``).Code; code != http.StatusNoContent {
		t.Fatalf("reactivate = %d", code)
	}
	if code := post("/drivers/32/reactivate", ``).Code; code != http.StatusConflict {
		t.Fatalf("second reactivate = %d", code)
	}
}
