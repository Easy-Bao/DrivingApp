package app

import (
	"math"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func matrixPricingConfig() PricingConfig {
	return PricingConfig{
		BaseFareAmount:         2000,
		BaseDistanceKm:         1,
		PerKilometerAmount:     300,
		AirportSurchargeAmount: 400,
		AirportPickupZone: PickupZone{
			Latitude:     7.8256,
			Longitude:    123.4596,
			RadiusMeters: 1000,
		},
		FareDiscountAmount:    400,
		PlatformCommissionBPS: 1500,
		RatingPricingConfig: RatingPricingConfig{
			MinimumRatingThreshold:          4.5,
			HighRatingBonusMultiplier:       1.05,
			LowRatingSurgePenaltyMultiplier: 1,
			BaseSurgeCap:                    2.5,
		},
	}
}

func TestPricingConfigChargesFirstKilometerThenEachStartedKilometer(t *testing.T) {
	config := matrixPricingConfig()
	if err := config.Validate(); err != nil {
		t.Fatalf("config.Validate returned error: %v", err)
	}
	cases := []struct {
		distanceKm float64
		want       int64
	}{
		{0.4, 2000},
		{1.0, 2000},
		{1.0000001, 2000},
		{1.0001, 2300},
		{1.1, 2300},
		{1.9999999999999998, 2300},
		{2.0, 2300},
		{2.0000000000000004, 2300},
		{2.0001, 2600},
		{2.1, 2600},
		{3.0, 2600},
		{5.6, 3500},
		{6.9, 3800},
		{12.0, 5300},
		{21.0, 8000},
	}
	for _, tc := range cases {
		if got := config.FareAmount(FareQuery{DistanceKm: tc.distanceKm, DurationMinutes: 30}); got != tc.want {
			t.Errorf("fare for %.4f km = %d, want %d", tc.distanceKm, got, tc.want)
		}
	}
}

func TestPricingConfigAddsAirportSurchargeOnlyForAirportPickups(t *testing.T) {
	config := matrixPricingConfig()
	airportLatitude, airportLongitude := 7.8261, 123.4601
	downtownLatitude, downtownLongitude := 7.8257, 123.4370

	breakdown, ok := config.FareBreakdown(FareQuery{
		DistanceKm:      5.3,
		PickupLatitude:  &airportLatitude,
		PickupLongitude: &airportLongitude,
	})
	if !ok || breakdown.AirportSurchargeAmount != 400 || breakdown.TotalAmount != 3900 {
		t.Fatalf("airport pickup breakdown = %+v, want 400 surcharge and 3900 total", breakdown)
	}

	if got := config.FareAmount(FareQuery{
		DistanceKm:      5.3,
		PickupLatitude:  &downtownLatitude,
		PickupLongitude: &downtownLongitude,
	}); got != 3500 {
		t.Fatalf("downtown pickup fare = %d, want 3500", got)
	}
	if got := config.FareAmount(FareQuery{DistanceKm: 5.3}); got != 3500 {
		t.Fatalf("fare without pickup = %d, want 3500", got)
	}
}

func TestPricingConfigChargesEachPersonAndAddsAdjustmentsOnce(t *testing.T) {
	config := matrixPricingConfig()
	config.PerMinuteAmount = 10
	airportLatitude, airportLongitude := 7.8256, 123.4596
	query := FareQuery{
		DistanceKm:      5.3,
		DurationMinutes: 12,
		PickupLatitude:  &airportLatitude,
		PickupLongitude: &airportLongitude,
		Discount:        domain.FareDiscountStudent,
	}
	config.AirportSurchargeAmount = 500

	for _, test := range []struct{ people, base, distance, time, total int64 }{
		{0, 2000, 1500, 120, 3720},
		{1, 2000, 1500, 120, 3720},
		{3, 6000, 4500, 360, 10960},
		{5, 10000, 7500, 600, 18200},
	} {
		query.PassengerCount = int(test.people)
		want := FareBreakdown{
			BaseAmount: test.base, DistanceAmount: test.distance, TimeAmount: test.time,
			AirportSurchargeAmount: 500, DiscountAmount: 400, TotalAmount: test.total,
		}
		if got, ok := config.FareBreakdown(query); !ok || got != want {
			t.Errorf("fare for %d people = %+v, %t, want %+v", test.people, got, ok, want)
		}
	}
}

func TestPricingConfigAppliesDeclaredDiscountAfterSurcharge(t *testing.T) {
	config := matrixPricingConfig()
	airportLatitude, airportLongitude := 7.8256, 123.4596

	for _, discount := range []domain.FareDiscount{
		domain.FareDiscountStudent,
		domain.FareDiscountSenior,
		domain.FareDiscountPWD,
	} {
		if got := config.FareAmount(FareQuery{DistanceKm: 1, Discount: discount}); got != 1600 {
			t.Fatalf("%s minimum fare = %d, want 1600", discount, got)
		}
	}

	breakdown, ok := config.FareBreakdown(FareQuery{
		DistanceKm:      5.3,
		PickupLatitude:  &airportLatitude,
		PickupLongitude: &airportLongitude,
		Discount:        domain.FareDiscountSenior,
	})
	if !ok || breakdown.DiscountAmount != 400 || breakdown.AirportSurchargeAmount != 400 || breakdown.TotalAmount != 3500 {
		t.Fatalf("discounted airport breakdown = %+v, want both adjustments and 3500 total", breakdown)
	}
}

func TestPricingConfigRejectsInvalidValues(t *testing.T) {
	cases := map[string]func(*PricingConfig){
		"zero base fare":               func(config *PricingConfig) { config.BaseFareAmount = 0 },
		"negative base distance":       func(config *PricingConfig) { config.BaseDistanceKm = -1 },
		"discount equal to base fare":  func(config *PricingConfig) { config.FareDiscountAmount = config.BaseFareAmount },
		"negative airport surcharge":   func(config *PricingConfig) { config.AirportSurchargeAmount = -1 },
		"airport zone without radius":  func(config *PricingConfig) { config.AirportPickupZone.RadiusMeters = 0 },
		"airport zone out of range":    func(config *PricingConfig) { config.AirportPickupZone.Latitude = 91 },
		"commission above one hundred": func(config *PricingConfig) { config.PlatformCommissionBPS = 10001 },
	}
	for name, mutate := range cases {
		config := matrixPricingConfig()
		mutate(&config)
		if err := config.Validate(); err == nil {
			t.Errorf("%s: expected invalid pricing configuration to be rejected", name)
		}
	}
}

func TestPricingConfigFareAmountGuardsInvalidInput(t *testing.T) {
	config := matrixPricingConfig()
	if got := config.FareAmount(FareQuery{DistanceKm: math.MaxFloat64}); got != 0 {
		t.Fatalf("FareAmount overflow = %d, want 0", got)
	}
	if got := config.FareAmount(FareQuery{DistanceKm: math.NaN(), DurationMinutes: 1}); got != 0 {
		t.Fatalf("FareAmount NaN = %d, want 0", got)
	}
	if got := config.FareAmount(FareQuery{DistanceKm: -1}); got != 0 {
		t.Fatalf("FareAmount negative distance = %d, want 0", got)
	}
}
