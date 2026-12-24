package app

import (
	"fmt"
	"math"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/geo"
)

const _billableDistanceToleranceKm = 1e-6

type RatingPricingConfig struct {
	MinimumRatingThreshold          float64 `json:"minimumRatingThreshold"`
	HighRatingBonusMultiplier       float64 `json:"highRatingBonusMultiplier"`
	LowRatingSurgePenaltyMultiplier float64 `json:"lowRatingSurgePenaltyMultiplier"`
	BaseSurgeCap                    float64 `json:"baseSurgeCap"`
}

type PickupZone struct {
	Latitude     float64 `json:"latitude"`
	Longitude    float64 `json:"longitude"`
	RadiusMeters float64 `json:"radiusMeters"`
}

func (zone PickupZone) Contains(latitude, longitude float64) bool {
	if !geo.ValidCoordinates(latitude, longitude) {
		return false
	}
	return geo.DistanceMeters(zone.Latitude, zone.Longitude, latitude, longitude) <= zone.RadiusMeters
}

type PricingConfig struct {
	BaseFareAmount         int64               `json:"baseFareAmount"`
	BaseDistanceKm         float64             `json:"baseDistanceKm"`
	PerKilometerAmount     int64               `json:"perKilometerAmount"`
	PerMinuteAmount        int64               `json:"perMinuteAmount"`
	AirportSurchargeAmount int64               `json:"airportSurchargeAmount"`
	AirportPickupZone      PickupZone          `json:"airportPickupZone"`
	FareDiscountAmount     int64               `json:"fareDiscountAmount"`
	PlatformCommissionBPS  int64               `json:"platformCommissionBPS"`
	RatingPricingConfig    RatingPricingConfig `json:"ratingPricingConfig"`
}

type FareQuery struct {
	DistanceKm      float64
	DurationMinutes float64
	PickupLatitude  *float64
	PickupLongitude *float64
	Discount        domain.FareDiscount
	PassengerCount  int
}

type FareBreakdown struct {
	BaseAmount             int64
	DistanceAmount         int64
	TimeAmount             int64
	AirportSurchargeAmount int64
	DiscountAmount         int64
	TotalAmount            int64
}

func (config PricingConfig) Validate() error {
	if config.BaseFareAmount <= 0 {
		return fmt.Errorf("base fare must be greater than zero")
	}
	if !isFiniteNonNegative(config.BaseDistanceKm) {
		return fmt.Errorf("base fare distance must be finite and not negative")
	}
	if config.PerKilometerAmount < 0 {
		return fmt.Errorf("per-kilometer fare cannot be negative")
	}
	if config.PerMinuteAmount < 0 {
		return fmt.Errorf("per-minute fare cannot be negative")
	}
	if config.AirportSurchargeAmount < 0 {
		return fmt.Errorf("airport surcharge cannot be negative")
	}
	if config.AirportSurchargeAmount > 0 {
		zone := config.AirportPickupZone
		if !geo.ValidCoordinates(zone.Latitude, zone.Longitude) || !isFinitePositive(zone.RadiusMeters) {
			return fmt.Errorf("airport pickup zone needs valid coordinates and a positive radius")
		}
	}
	if config.FareDiscountAmount < 0 || config.FareDiscountAmount >= config.BaseFareAmount {
		return fmt.Errorf("fare discount must be at least zero and below the base fare")
	}
	if config.PlatformCommissionBPS < 0 || config.PlatformCommissionBPS > 10000 {
		return fmt.Errorf("platform commission must be between 0 and 10000 basis points")
	}

	rating := config.RatingPricingConfig
	if rating.MinimumRatingThreshold < 0 || rating.MinimumRatingThreshold > 5 {
		return fmt.Errorf("minimum rating threshold must be between 0 and 5")
	}
	if !isFinitePositive(rating.HighRatingBonusMultiplier) {
		return fmt.Errorf("high-rating bonus multiplier must be finite and greater than zero")
	}
	if !isFinitePositive(rating.LowRatingSurgePenaltyMultiplier) {
		return fmt.Errorf("low-rating penalty multiplier must be finite and greater than zero")
	}
	if !isFinitePositive(rating.BaseSurgeCap) {
		return fmt.Errorf("base surge cap must be finite and greater than zero")
	}
	return nil
}

func (config PricingConfig) FareAmount(query FareQuery) int64 {
	breakdown, ok := config.FareBreakdown(query)
	if !ok {
		return 0
	}
	return breakdown.TotalAmount
}

func (config PricingConfig) FareBreakdown(query FareQuery) (FareBreakdown, bool) {
	if config.BaseFareAmount <= 0 || config.PerKilometerAmount < 0 || config.PerMinuteAmount < 0 {
		return FareBreakdown{}, false
	}
	if !isFiniteNonNegative(config.BaseDistanceKm) {
		return FareBreakdown{}, false
	}
	if !isFiniteNonNegative(query.DistanceKm) || !isFiniteNonNegative(query.DurationMinutes) {
		return FareBreakdown{}, false
	}

	extraKilometers := query.DistanceKm - config.BaseDistanceKm
	billableKilometers := max(0, math.Ceil(extraKilometers-_billableDistanceToleranceKm))
	people := float64(domain.PassengerCountOrOne(query.PassengerCount))
	baseAmount := float64(config.BaseFareAmount) * people
	distanceAmount := billableKilometers * float64(config.PerKilometerAmount) * people
	timeAmount := math.Round(query.DurationMinutes*float64(config.PerMinuteAmount)) * people

	var breakdown FareBreakdown
	if config.AirportSurchargeAmount > 0 && query.PickupLatitude != nil && query.PickupLongitude != nil &&
		config.AirportPickupZone.Contains(*query.PickupLatitude, *query.PickupLongitude) {
		breakdown.AirportSurchargeAmount = config.AirportSurchargeAmount
	}
	if query.Discount.Applies() {
		breakdown.DiscountAmount = config.FareDiscountAmount
	}

	total := baseAmount + distanceAmount + timeAmount +
		float64(breakdown.AirportSurchargeAmount) - float64(breakdown.DiscountAmount)
	if math.IsNaN(total) || math.IsInf(total, 0) || total >= float64(math.MaxInt64) || total <= 0 {
		return FareBreakdown{}, false
	}
	breakdown.BaseAmount = int64(baseAmount)
	breakdown.DistanceAmount = int64(distanceAmount)
	breakdown.TimeAmount = int64(timeAmount)
	breakdown.TotalAmount = int64(total)
	return breakdown, true
}

func (config PricingConfig) ServiceConfigJSON() map[string]any {
	return map[string]any{
		"id":                  "solo",
		"serviceName":         "Solo Ride",
		"baseFare":            float64(config.BaseFareAmount) / 100,
		"baseDistanceKm":      config.BaseDistanceKm,
		"perKmRate":           float64(config.PerKilometerAmount) / 100,
		"perMinuteRate":       float64(config.PerMinuteAmount) / 100,
		"airportSurcharge":    float64(config.AirportSurchargeAmount) / 100,
		"fareDiscount":        float64(config.FareDiscountAmount) / 100,
		"ratingPricingConfig": config.RatingPricingConfig,
	}
}

func (config PricingConfig) FareConfigsJSON() map[string]any {
	service := config.ServiceConfigJSON()
	service["base_fare_amount"] = config.BaseFareAmount
	service["base_distance_km"] = config.BaseDistanceKm
	service["per_kilometer_amount"] = config.PerKilometerAmount
	service["per_minute_amount"] = config.PerMinuteAmount
	service["airport_surcharge_amount"] = config.AirportSurchargeAmount
	service["fare_discount_amount"] = config.FareDiscountAmount
	service["platform_commission_bps"] = config.PlatformCommissionBPS
	service["rating_pricing_config"] = config.RatingPricingConfig
	return service
}

func (config PricingConfig) RatingConfigJSON() RatingPricingConfig {
	return config.RatingPricingConfig
}

func isFinitePositive(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0) && value > 0
}

func isFiniteNonNegative(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0) && value >= 0
}
