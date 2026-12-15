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

type paymentStoreStub struct {
	view     domain.SettlementView
	resolved map[int]string
	adminID  int
}

func (stub *paymentStoreStub) Settlements(_ context.Context, view domain.SettlementView, settlementID int, _ int) ([]domain.Settlement, error) {
	stub.view = view
	if settlementID == 404 {
		return nil, nil
	}
	return []domain.Settlement{{ID: 11, Reference: "7016", RideStatus: "completed", GrossFare: 8000, CashOutcome: "partial", CashReceived: 5000}}, nil
}

func (stub *paymentStoreStub) ResolveSettlement(_ context.Context, settlementID, adminID int, resolution, note string, _ time.Time) error {
	if settlementID == 12 {
		return domain.ErrSettlementNotResolvable
	}
	stub.resolved[settlementID] = resolution + ":" + note
	stub.adminID = adminID
	return nil
}

func (stub *paymentStoreStub) WalletLedger(context.Context, int) ([]domain.WalletLedgerEntry, error) {
	return []domain.WalletLedgerEntry{{ID: 1, Amount: 7200, CommissionAmount: 800, Kind: "cash_trip"}}, nil
}

func (stub *paymentStoreStub) DriverEarnings(context.Context, int) ([]domain.DriverEarnings, error) {
	return []domain.DriverEarnings{{DriverID: 3, Balance: 14596, GrossPaid: 17168, UnconfirmedTrips: 2}}, nil
}

func TestPaymentEndpoints(t *testing.T) {
	stub := &paymentStoreStub{resolved: map[int]string{}}
	handler := NewHandler(Services{Payments: adminapp.NewPaymentService(stub)})
	manager := security.NewTokenManager("admin-payment-handler-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	router := chi.NewRouter()
	router.Use(middleware.RequireAuth(manager))
	router.Get("/settlements", handler.Settlements)
	router.Get("/settlements/{id}", handler.Settlement)
	router.Post("/settlements/{id}/resolve", handler.ResolveSettlement)
	router.Get("/wallet-ledger", handler.WalletLedger)
	router.Get("/driver-earnings", handler.DriverEarnings)
	send := func(method, path, body string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(method, path, strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		router.ServeHTTP(recorder, request)
		return recorder
	}

	list := send(http.MethodGet, "/settlements?view=attention", "")
	if list.Code != http.StatusOK || stub.view != domain.SettlementViewAttention ||
		!strings.Contains(list.Body.String(), `"cash_outcome":"partial","cash_received_amount":5000`) {
		t.Fatalf("list = %d %s", list.Code, list.Body.String())
	}
	if code := send(http.MethodGet, "/settlements?view=nope", "").Code; code != http.StatusBadRequest {
		t.Fatalf("bad view = %d", code)
	}
	if code := send(http.MethodGet, "/settlements/404", "").Code; code != http.StatusNotFound {
		t.Fatalf("missing = %d", code)
	}
	for _, test := range []struct {
		path, body string
		status     int
	}{
		{"/settlements/11/resolve", `{"resolution":"paid","note":"x"}`, http.StatusUnprocessableEntity},
		{"/settlements/11/resolve", `{"resolution":"waived","note":" "}`, http.StatusUnprocessableEntity},
		{"/settlements/12/resolve", `{"resolution":"waived","note":"Rider short"}`, http.StatusConflict},
		{"/settlements/11/resolve", `{"resolution":" Waived ","note":" Rider short ₱30 "}`, http.StatusNoContent},
	} {
		if got := send(http.MethodPost, test.path, test.body).Code; got != test.status {
			t.Fatalf("%s %s = %d, want %d", test.path, test.body, got, test.status)
		}
	}
	if stub.resolved[11] != "waived:Rider short ₱30" || stub.adminID != 9 {
		t.Fatalf("resolved = %+v by %d", stub.resolved, stub.adminID)
	}
	if body := send(http.MethodGet, "/wallet-ledger", "").Body.String(); !strings.Contains(body, `"commission_amount":800`) {
		t.Fatalf("ledger = %s", body)
	}
	if body := send(http.MethodGet, "/driver-earnings", "").Body.String(); !strings.Contains(body, `"unconfirmed_trips":2`) {
		t.Fatalf("earnings = %s", body)
	}
}
