package http

import (
	"bytes"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	dispatchapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

func TestCreateSessionRejectsUnsupportedChoices(t *testing.T) {
	tests := []struct{ name, field, message string }{
		{"payment type", `"payment_method":"card"`, "Choose a valid payment type."},
		{"nobody riding", `"passenger_count":0`, "Choose 1 to 5 passengers."},
		{"more people than seats", `"passenger_count":6`, "Choose 1 to 5 passengers."},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			recorder := createSession(t, test.field)
			if recorder.Code != http.StatusBadRequest {
				t.Fatalf("status = %d; body = %s", recorder.Code, recorder.Body.String())
			}
			if !bytes.Contains(recorder.Body.Bytes(), []byte(test.message)) {
				t.Fatalf("body = %s", recorder.Body.String())
			}
		})
	}
}

func createSession(t *testing.T, field string) *httptest.ResponseRecorder {
	t.Helper()
	verifier := security.NewTokenManager("test-secret")
	mux := chi.NewRouter()
	NewRouter(Dependencies{
		Service:  dispatchapp.NewService(dispatchapp.Dependencies{Store: &declineStore{}}),
		Verifier: verifier,
	}).RegisterRoutes(mux)
	token, err := verifier.IssueWithRole("201", security.RolePassenger)
	if err != nil {
		t.Fatal(err)
	}
	body := []byte(`{"pickup_latitude":7.8,"pickup_longitude":123.4,"pickup_name":"Pickup",` +
		`"dropoff_latitude":7.81,"dropoff_longitude":123.41,"dropoff_name":"Dropoff",` +
		`"distance_km":1.2,"duration_minutes":5,` + field + `}`)
	request := httptest.NewRequest(http.MethodPost, "/api/v1/bids", bytes.NewReader(body))
	request.Header.Set("Authorization", "Bearer "+token)
	request.Header.Set("Content-Type", "application/json")
	recorder := httptest.NewRecorder()

	mux.ServeHTTP(recorder, request)
	return recorder
}

func TestFullDriverIsExplainedToThePassenger(t *testing.T) {
	recorder := httptest.NewRecorder()

	writeDispatchError(recorder, fmt.Errorf("create bid session: %w", ridedomain.ErrDriverCapacityReached))

	body := recorder.Body.String()
	if recorder.Code != http.StatusConflict || !strings.Contains(body, `"code":"not_enough_seats"`) ||
		!strings.Contains(body, `"message":"There are not enough free seats for this booking."`) {
		t.Fatalf("response = %d, %s", recorder.Code, body)
	}
}
