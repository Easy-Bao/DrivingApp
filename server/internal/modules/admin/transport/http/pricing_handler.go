package http

import (
	"errors"
	"net/http"
	"time"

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

type airportZoneResponse struct {
	Latitude     float64 `json:"latitude"`
	Longitude    float64 `json:"longitude"`
	RadiusMeters float64 `json:"radius_meters"`
}

type ratingPricingResponse struct {
	MinimumRating    float64 `json:"minimum_rating"`
	HighRatingBonus  float64 `json:"high_rating_bonus"`
	LowRatingPenalty float64 `json:"low_rating_penalty"`
	SurgeCap         float64 `json:"surge_cap"`
}

type pricingSectionResponse struct {
	BaseFare         int64                 `json:"base_fare"`
	BaseDistanceKm   float64               `json:"base_distance_km"`
	PerKilometer     int64                 `json:"per_kilometer"`
	PerMinute        int64                 `json:"per_minute"`
	AirportSurcharge int64                 `json:"airport_surcharge"`
	FareDiscount     int64                 `json:"fare_discount"`
	CommissionBPS    int64                 `json:"commission_bps"`
	AirportZone      airportZoneResponse   `json:"airport_zone"`
	RatingPricing    ratingPricingResponse `json:"rating_pricing"`
	Customized       bool                  `json:"customized"`
	UpdatedAt        *time.Time            `json:"updated_at"`
	UpdatedByName    string                `json:"updated_by_name"`
}

type operationsSectionResponse struct {
	PassengerWaitSeconds        int64   `json:"passenger_wait_seconds"`
	DriverLocationMaxAgeSeconds int64   `json:"driver_location_max_age_seconds"`
	ArrivalRadiusMeters         float64 `json:"arrival_radius_meters"`
	BidSessionSeconds           int64   `json:"bid_session_seconds"`
	ReportingTimezone           string  `json:"reporting_timezone"`
}

type pricingSettingsResponse struct {
	Pricing    pricingSectionResponse    `json:"pricing"`
	Operations operationsSectionResponse `json:"operations"`
}

func newPricingBody(pricing domain.PricingSettings, operational domain.OperationalSettings) pricingSettingsResponse {
	return pricingSettingsResponse{
		Pricing: pricingSectionResponse{
			BaseFare:         pricing.BaseFare,
			BaseDistanceKm:   pricing.BaseDistanceKm,
			PerKilometer:     pricing.PerKilometer,
			PerMinute:        pricing.PerMinute,
			AirportSurcharge: pricing.AirportSurcharge,
			FareDiscount:     pricing.FareDiscount,
			CommissionBPS:    pricing.CommissionBPS,
			AirportZone: airportZoneResponse{
				Latitude:     pricing.AirportZone.Latitude,
				Longitude:    pricing.AirportZone.Longitude,
				RadiusMeters: pricing.AirportZone.RadiusMeters,
			},
			RatingPricing: ratingPricingResponse{
				MinimumRating:    pricing.RatingPricing.MinimumRating,
				HighRatingBonus:  pricing.RatingPricing.HighRatingBonus,
				LowRatingPenalty: pricing.RatingPricing.LowRatingPenalty,
				SurgeCap:         pricing.RatingPricing.SurgeCap,
			},
			Customized:    pricing.Customized,
			UpdatedAt:     pricing.UpdatedAt,
			UpdatedByName: pricing.UpdatedByName,
		},
		Operations: operationsSectionResponse{
			PassengerWaitSeconds:        int64(operational.PassengerWait.Seconds()),
			DriverLocationMaxAgeSeconds: int64(operational.DriverLocationMaxAge.Seconds()),
			ArrivalRadiusMeters:         operational.ArrivalRadiusMeters,
			BidSessionSeconds:           int64(operational.BidSessionDuration.Seconds()),
			ReportingTimezone:           operational.ReportingTimezone,
		},
	}
}

func writePricingError(w http.ResponseWriter, err error) {
	if pricingErr, ok := errors.AsType[domain.PricingError](err); ok {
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
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSmallPayloadBytes) != nil {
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
	response.JSON(w, http.StatusOK, newPricingBody(pricing, handler.pricing.Operational()))
}
