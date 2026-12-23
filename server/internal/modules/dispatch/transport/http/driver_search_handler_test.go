package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	dispatchapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type driverSearchStoreStub struct {
	saved   []domain.DriverSearch
	removed []int
}

func (stub *driverSearchStoreStub) Save(_ context.Context, search domain.DriverSearch) error {
	stub.saved = append(stub.saved, search)
	return nil
}

func (stub *driverSearchStoreStub) Remove(_ context.Context, passengerID int) error {
	stub.removed = append(stub.removed, passengerID)
	return nil
}

func (stub *driverSearchStoreStub) Running(context.Context, int) ([]domain.DriverSearch, error) {
	return nil, nil
}

func (stub *driverSearchStoreStub) Claim(context.Context, domain.DriverSearch) (bool, error) {
	return false, nil
}

func TestDriverSearchBelongsToTheSignedInPassenger(t *testing.T) {
	store := &driverSearchStoreStub{}
	verifier := security.NewTokenManager("test-secret")
	mux := chi.NewRouter()
	NewRouter(Dependencies{
		DriverSearches: dispatchapp.NewDriverSearchService(dispatchapp.DriverSearchDependencies{
			Store:             store,
			HasDriverNearby:   func(context.Context, float64, float64) (bool, error) { return false, nil },
			NotifyDriverFound: func(int) {},
			NotifyNoDriver:    func(int) {},
		}),
		Verifier: verifier,
	}).RegisterRoutes(mux)

	const pickup = `{"pickup_latitude":7.8,"pickup_longitude":123.4}`
	for _, test := range []struct {
		name, method, role, body string
		status                   int
	}{
		{"signed out", http.MethodPut, "", pickup, http.StatusUnauthorized},
		{"driver", http.MethodPut, security.RoleDriver, pickup, http.StatusForbidden},
		{"missing pickup", http.MethodPut, security.RolePassenger, `{}`, http.StatusBadRequest},
		{"invalid pickup", http.MethodPut, security.RolePassenger, `{"pickup_latitude":97,"pickup_longitude":1}`, http.StatusBadRequest},
		{"continue", http.MethodPut, security.RolePassenger, pickup, http.StatusNoContent},
		{"stop", http.MethodDelete, security.RolePassenger, "", http.StatusNoContent},
	} {
		t.Run(test.name, func(t *testing.T) {
			request := httptest.NewRequest(test.method, "/api/v1/driver-searches/current", strings.NewReader(test.body))
			if test.role != "" {
				token, err := verifier.IssueWithRole("3", test.role)
				if err != nil {
					t.Fatal(err)
				}
				request.Header.Set("Authorization", "Bearer "+token)
			}
			recorder := httptest.NewRecorder()
			mux.ServeHTTP(recorder, request)
			if recorder.Code != test.status {
				t.Fatalf("status = %d, want %d; body = %s", recorder.Code, test.status, recorder.Body)
			}
		})
	}
	if len(store.saved) != 1 || store.saved[0].PassengerID != 3 || store.saved[0].PickupLatitude != 7.8 {
		t.Fatalf("saved = %+v", store.saved)
	}
	if len(store.removed) != 1 || store.removed[0] != 3 {
		t.Fatalf("removed = %v", store.removed)
	}
}
