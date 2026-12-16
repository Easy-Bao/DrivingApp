package app

import (
	"context"
	"errors"

	admindomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	rideapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
)

type adminPricingManager struct {
	source *rideapplication.PricingSource
}

func (manager adminPricingManager) Pricing(context.Context) (admindomain.PricingSettings, error) {
	if manager.source == nil {
		return admindomain.PricingSettings{}, admindomain.ErrPricingUnavailable
	}
	return adminPricingSettings(manager.source.Snapshot()), nil
}

func (manager adminPricingManager) UpdatePricing(
	ctx context.Context,
	update admindomain.PricingUpdate,
	adminID int,
) (admindomain.PricingSettings, error) {
	if manager.source == nil {
		return admindomain.PricingSettings{}, admindomain.ErrPricingUnavailable
	}
	next := manager.source.Current()
	next.BaseFareAmount = update.BaseFare
	next.BaseDistanceKm = update.BaseDistanceKm
	next.PerKilometerAmount = update.PerKilometer
	next.PerMinuteAmount = update.PerMinute
	next.AirportSurchargeAmount = update.AirportSurcharge
	next.FareDiscountAmount = update.FareDiscount
	next.PlatformCommissionBPS = update.CommissionBPS
	if err := next.Validate(); err != nil {
		return admindomain.PricingSettings{}, admindomain.PricingError{Message: "These prices are not valid: " + err.Error() + "."}
	}
	stored, err := manager.source.Update(ctx, next, adminID)
	if err != nil {
		if errors.Is(err, rideapplication.ErrPricingStoreUnavailable) {
			return admindomain.PricingSettings{}, admindomain.ErrPricingUnavailable
		}
		return admindomain.PricingSettings{}, err
	}
	return adminPricingSettings(stored), nil
}

func adminPricingSettings(stored rideapplication.StoredPricing) admindomain.PricingSettings {
	config := stored.Config
	settings := admindomain.PricingSettings{
		PricingUpdate: admindomain.PricingUpdate{
			BaseFare:         config.BaseFareAmount,
			BaseDistanceKm:   config.BaseDistanceKm,
			PerKilometer:     config.PerKilometerAmount,
			PerMinute:        config.PerMinuteAmount,
			AirportSurcharge: config.AirportSurchargeAmount,
			FareDiscount:     config.FareDiscountAmount,
			CommissionBPS:    config.PlatformCommissionBPS,
		},
		AirportZone: admindomain.AirportZone{
			Latitude:     config.AirportPickupZone.Latitude,
			Longitude:    config.AirportPickupZone.Longitude,
			RadiusMeters: config.AirportPickupZone.RadiusMeters,
		},
		RatingPricing: admindomain.RatingPricing{
			MinimumRating:    config.RatingPricingConfig.MinimumRatingThreshold,
			HighRatingBonus:  config.RatingPricingConfig.HighRatingBonusMultiplier,
			LowRatingPenalty: config.RatingPricingConfig.LowRatingSurgePenaltyMultiplier,
			SurgeCap:         config.RatingPricingConfig.BaseSurgeCap,
		},
		Customized:    stored.Customized,
		UpdatedByName: stored.UpdatedByName,
	}
	if !stored.UpdatedAt.IsZero() {
		updatedAt := stored.UpdatedAt.UTC()
		settings.UpdatedAt = &updatedAt
	}
	return settings
}
