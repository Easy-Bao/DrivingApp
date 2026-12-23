package http

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type lostItemStoreStub struct {
	err error
}

func (stub lostItemStoreStub) LostItemReports(context.Context, domain.ListQuery, int) ([]domain.LostItemReport, error) {
	if stub.err != nil {
		return nil, stub.err
	}
	answered := time.Date(2026, 12, 21, 13, 30, 0, 0, time.FixedZone("PHT", 8*60*60))
	return []domain.LostItemReport{
		{
			ID: 2, RideID: 40, Reference: "7016", Description: "Black umbrella", Status: domain.LostItemPending,
			ReportedAt: time.Date(2026, 12, 21, 4, 0, 0, 0, time.UTC),
			Rider:      domain.TripParty{ID: 5, Name: "Rider A", Phone: "+639170000011"},
			Driver:     domain.TripParty{ID: 6, Name: "Driver A", Phone: "+639170000012"},
			Pickup:     "Plaza", Dropoff: "Port",
		},
		{
			ID: 1, RideID: 39, Reference: "7015", Description: "Blue wallet", Status: domain.LostItemFound,
			DriverNote: "Kept it at the terminal.", ReportedAt: time.Date(2026, 12, 20, 4, 0, 0, 0, time.UTC),
			RespondedAt: &answered,
		},
	}, nil
}

func TestLostItemReportsAreListedForAdminsOnly(t *testing.T) {
	manager := security.NewTokenManager("admin-lost-item-handler-test-secret")
	newMux := func(store lostItemStoreStub) *chi.Mux {
		mux := chi.NewRouter()
		NewRouter(RouterDependencies{
			Services: Services{LostItems: adminapp.NewLostItemService(store)},
			Verifier: manager,
		}).RegisterRoutes(mux)
		return mux
	}
	get := func(mux *chi.Mux, role string) *httptest.ResponseRecorder {
		request := httptest.NewRequest(http.MethodGet, api.V1Prefix+"/admin/lost-item-reports", nil)
		if role != "" {
			token, err := manager.IssueWithRole("9", role)
			if err != nil {
				t.Fatal(err)
			}
			request.Header.Set("Authorization", "Bearer "+token)
		}
		writer := httptest.NewRecorder()
		mux.ServeHTTP(writer, request)
		return writer
	}
	mux := newMux(lostItemStoreStub{})

	if writer := get(mux, ""); writer.Code != http.StatusUnauthorized {
		t.Fatalf("anonymous status = %d, want 401", writer.Code)
	}
	for _, role := range []string{security.RoleDriver, security.RolePassenger} {
		if writer := get(mux, role); writer.Code != http.StatusForbidden {
			t.Fatalf("%s status = %d, want 403", role, writer.Code)
		}
	}

	writer := get(mux, security.RoleAdmin)
	body := writer.Body.String()
	for _, want := range []string{
		`"status":"pending"`,
		`"responded_at":null`,
		`"rider":{"id":5,"name":"Rider A","phone":"+639170000011"}`,
		`"driver":{"id":6,"name":"Driver A","phone":"+639170000012"}`,
		`"reported_at":"2026-12-21T04:00:00Z"`,
		`"status":"found","driver_note":"Kept it at the terminal."`,
		`"responded_at":"2026-12-21T05:30:00Z"`,
		`"has_more":false`,
	} {
		if writer.Code != http.StatusOK || !strings.Contains(body, want) {
			t.Fatalf("admin list = %d %s; missing %s", writer.Code, body, want)
		}
	}

	failing := get(newMux(lostItemStoreStub{err: errors.New("relation does not exist")}), security.RoleAdmin)
	if failing.Code != http.StatusInternalServerError || strings.Contains(failing.Body.String(), "relation") {
		t.Fatalf("failure = %d %s; want 500 without database details", failing.Code, failing.Body.String())
	}
}
