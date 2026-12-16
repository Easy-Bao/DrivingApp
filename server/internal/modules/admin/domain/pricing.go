package domain

import (
	"errors"
	"math"
	"time"
)

var ErrPricingUnavailable = errors.New("pricing settings are unavailable")

type PricingError struct {
	Message string
}

func (err PricingError) Error() string {
	return err.Message
}

type PricingUpdate struct {
	BaseFare         int64
	BaseDistanceKm   float64
	PerKilometer     int64
	PerMinute        int64
	AirportSurcharge int64
	FareDiscount     int64
	CommissionBPS    int64
}

const (
	MaxBaseFare         int64   = 100_000
	MaxDistanceKm       float64 = 50
	MaxPerKilometer     int64   = 50_000
	MaxPerMinute        int64   = 10_000
	MaxAirportSurcharge int64   = 100_000
	MaxCommissionBPS    int64   = 5_000
)

func (update PricingUpdate) Validate() error {
	switch {
	case update.BaseFare <= 0 || update.BaseFare > MaxBaseFare:
		return PricingError{Message: "Base fare must be between ₱0.01 and ₱1,000."}
	case math.IsNaN(update.BaseDistanceKm) || update.BaseDistanceKm < 0 || update.BaseDistanceKm > MaxDistanceKm:
		return PricingError{Message: "Included distance must be between 0 and 50 km."}
	case update.PerKilometer < 0 || update.PerKilometer > MaxPerKilometer:
		return PricingError{Message: "Per kilometer rate must be between ₱0 and ₱500."}
	case update.PerMinute < 0 || update.PerMinute > MaxPerMinute:
		return PricingError{Message: "Per minute rate must be between ₱0 and ₱100."}
	case update.AirportSurcharge < 0 || update.AirportSurcharge > MaxAirportSurcharge:
		return PricingError{Message: "Airport surcharge must be between ₱0 and ₱1,000."}
	case update.FareDiscount < 0 || update.FareDiscount >= update.BaseFare:
		return PricingError{Message: "Discount must be at least ₱0 and below the base fare."}
	case update.CommissionBPS < 0 || update.CommissionBPS > MaxCommissionBPS:
		return PricingError{Message: "Commission must be between 0% and 50%."}
	}
	return nil
}

type AirportZone struct {
	Latitude     float64
	Longitude    float64
	RadiusMeters float64
}

type RatingPricing struct {
	MinimumRating    float64
	HighRatingBonus  float64
	LowRatingPenalty float64
	SurgeCap         float64
}

type PricingSettings struct {
	PricingUpdate
	AirportZone   AirportZone
	RatingPricing RatingPricing
	Customized    bool
	UpdatedAt     *time.Time
	UpdatedByName string
}

type OperationalSettings struct {
	PassengerWait        time.Duration
	DriverLocationMaxAge time.Duration
	ArrivalRadiusMeters  float64
	BidSessionDuration   time.Duration
	ReportingTimezone    string
}
