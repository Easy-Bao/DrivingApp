package http

import (
	"errors"
	"net/http"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type pricingRequest struct {
	BaseFare         int64   `json:"base_fare"`
	BaseDistanceKm   float64 `json:"base_distance_km"`
	PerKilometer     int64   `json:"per_kilometer"`
	PerMinute        int64   `json:"per_minute"`
	AirportSurcharge int64   `json:"airport_surcharge"`
	FareDiscount     int64   `json:"fare_discount"`
	CommissionBPS    int64   `json:"commission_bps"`
}

func newPricingBody(pricing domain.PricingSettings, operational domain.OperationalSettings) map[string]any {
	return map[string]any{
		"pricing": map[string]any{
			"base_fare":         pricing.BaseFare,
			"base_distance_km":  pricing.BaseDistanceKm,
			"per_kilometer":     pricing.PerKilometer,
			"per_minute":        pricing.PerMinute,
			"airport_surcharge": pricing.AirportSurcharge,
			"fare_discount":     pricing.FareDiscount,
			"commission_bps":    pricing.CommissionBPS,
			"airport_zone": map[string]any{
				"latitude":      pricing.AirportZone.Latitude,
				"longitude":     pricing.AirportZone.Longitude,
				"radius_meters": pricing.AirportZone.RadiusMeters,
			},
			"rating_pricing": map[string]any{
				"minimum_rating":     pricing.RatingPricing.MinimumRating,
				"high_rating_bonus":  pricing.RatingPricing.HighRatingBonus,
				"low_rating_penalty": pricing.RatingPricing.LowRatingPenalty,
				"surge_cap":          pricing.RatingPricing.SurgeCap,
			},
			"customized":      pricing.Customized,
			"updated_at":      pricing.UpdatedAt,
			"updated_by_name": pricing.UpdatedByName,
		},
		"operations": map[string]any{
			"passenger_wait_seconds":          int64(operational.PassengerWait.Seconds()),
			"driver_location_max_age_seconds": int64(operational.DriverLocationMaxAge.Seconds()),
			"arrival_radius_meters":           operational.ArrivalRadiusMeters,
			"bid_session_seconds":             int64(operational.BidSessionDuration.Seconds()),
			"reporting_timezone":              operational.ReportingTimezone,
		},
	}
}

func writePricingError(w http.ResponseWriter, err error) {
	var pricingErr domain.PricingError
	if errors.As(err, &pricingErr) {
		response.Error(w, http.StatusUnprocessableEntity, pricingErr.Message)
		return
	}
	response.Error(w, http.StatusInternalServerError, "Pricing is temporarily unavailable.")
}

func (handler *Handler) Pricing(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.pricing == nil {
		response.Error(w, http.StatusInternalServerError, "Pricing is temporarily unavailable.")
		return
	}
	pricing, operational, err := handler.pricing.Settings(r.Context())
	if err != nil {
		writePricingError(w, err)
		return
	}
	response.JSON(w, http.StatusOK, newPricingBody(pricing, operational))
}

func (handler *Handler) UpdatePricing(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.pricing == nil {
		response.Error(w, http.StatusInternalServerError, "Pricing is temporarily unavailable.")
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	var payload pricingRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSafetyPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid pricing payload")
		return
	}
	pricing, err := handler.pricing.Update(r.Context(), domain.PricingUpdate{
		BaseFare:         payload.BaseFare,
		BaseDistanceKm:   payload.BaseDistanceKm,
		PerKilometer:     payload.PerKilometer,
		PerMinute:        payload.PerMinute,
		AirportSurcharge: payload.AirportSurcharge,
		FareDiscount:     payload.FareDiscount,
		CommissionBPS:    payload.CommissionBPS,
	}, adminID)
	if err != nil {
		writePricingError(w, err)
		return
	}
	_, operational, _ := handler.pricing.Settings(r.Context())
	response.JSON(w, http.StatusOK, newPricingBody(pricing, operational))
}
