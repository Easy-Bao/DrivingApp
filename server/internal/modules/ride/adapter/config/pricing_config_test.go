package config

import "testing"

func TestLoadPricingConfigReadsTheServerSource(t *testing.T) {
	config, err := LoadPricingConfig()
	if err != nil {
		t.Fatalf("LoadPricingConfig returned error: %v", err)
	}
	if config.BaseFareAmount != 2000 ||
		config.BaseDistanceKm != 1 ||
		config.PerKilometerAmount != 300 ||
		config.PerMinuteAmount != 0 ||
		config.AirportSurchargeAmount != 400 ||
		config.FareDiscountAmount != 400 {
		t.Fatalf("unexpected fare configuration: %#v", config)
	}
	if config.RatingPricingConfig.MinimumRatingThreshold != 4.5 {
		t.Fatalf("unexpected rating configuration: %#v", config.RatingPricingConfig)
	}
}
