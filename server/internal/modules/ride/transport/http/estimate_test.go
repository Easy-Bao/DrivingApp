package http

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
)

func TestEstimateItemizesMatrixFareWithAirportSurchargeAndDiscount(t *testing.T) {
	service := application.NewService(application.Dependencies{
		PricingConfig: application.PricingConfig{
			BaseFareAmount:         2000,
			BaseDistanceKm:         1,
			PerKilometerAmount:     300,
			AirportSurchargeAmount: 400,
			AirportPickupZone: application.PickupZone{
				Latitude:     7.8256,
				Longitude:    123.4596,
				RadiusMeters: 1000,
			},
			FareDiscountAmount: 400,
		},
	})
	handler := NewHandler(Dependencies{Service: service})

	recorder := httptest.NewRecorder()
	handler.Estimate(recorder, httptest.NewRequest(http.MethodPost, "/fares/estimate", strings.NewReader(
		`{"distance_km":5.3,"duration_minutes":12,"origin_latitude":7.8258,"origin_longitude":123.4598,`+
			`"destination_latitude":7.8257,"destination_longitude":123.4370,"fare_discount":"senior"}`,
	)))
	if recorder.Code != http.StatusOK {
		t.Fatalf("Estimate status = %d, body = %s", recorder.Code, recorder.Body)
	}
	var body map[string]float64
	if err := json.Unmarshal(recorder.Body.Bytes(), &body); err != nil {
		t.Fatalf("decode estimate: %v", err)
	}
	want := map[string]float64{
		"base_fare":         20,
		"distance_charge":   15,
		"time_charge":       0,
		"airport_surcharge": 4,
		"fare_discount":     4,
		"fare_amount":       3500,
		"total_fare":        35,
	}
	for key, value := range want {
		if body[key] != value {
			t.Errorf("%s = %v, want %v", key, body[key], value)
		}
	}
}

func TestEstimateRejectsUnknownFareDiscount(t *testing.T) {
	service := application.NewService(application.Dependencies{
		PricingConfig: application.PricingConfig{BaseFareAmount: 2000},
	})
	handler := NewHandler(Dependencies{Service: service})

	recorder := httptest.NewRecorder()
	handler.Estimate(recorder, httptest.NewRequest(http.MethodPost, "/fares/estimate", strings.NewReader(
		`{"distance_km":2,"duration_minutes":5,"fare_discount":"vip"}`,
	)))
	if recorder.Code != http.StatusBadRequest {
		t.Fatalf("Estimate status = %d, want 400", recorder.Code)
	}
}
