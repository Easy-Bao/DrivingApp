package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type PricingManager interface {
	Pricing(ctx context.Context) (domain.PricingSettings, error)
	UpdatePricing(ctx context.Context, update domain.PricingUpdate, adminID int) (domain.PricingSettings, error)
}

type PricingService struct {
	manager     PricingManager
	operational domain.OperationalSettings
}

func NewPricingService(manager PricingManager, operational domain.OperationalSettings) *PricingService {
	return &PricingService{manager: manager, operational: operational}
}

func (service *PricingService) Operational() domain.OperationalSettings {
	if service == nil {
		return domain.OperationalSettings{}
	}
	return service.operational
}

func (service *PricingService) Settings(ctx context.Context) (domain.PricingSettings, domain.OperationalSettings, error) {
	if service == nil || service.manager == nil {
		return domain.PricingSettings{}, domain.OperationalSettings{}, domain.ErrPricingUnavailable
	}
	pricing, err := service.manager.Pricing(ctx)
	if err != nil {
		return domain.PricingSettings{}, domain.OperationalSettings{}, fmt.Errorf("read pricing: %w", err)
	}
	return pricing, service.operational, nil
}

func (service *PricingService) Update(
	ctx context.Context,
	update domain.PricingUpdate,
	adminID int,
) (domain.PricingSettings, error) {
	if service == nil || service.manager == nil {
		return domain.PricingSettings{}, domain.ErrPricingUnavailable
	}
	if err := update.Validate(); err != nil {
		return domain.PricingSettings{}, err
	}
	pricing, err := service.manager.UpdatePricing(ctx, update, adminID)
	if err != nil {
		return domain.PricingSettings{}, fmt.Errorf("update pricing: %w", err)
	}
	return pricing, nil
}
