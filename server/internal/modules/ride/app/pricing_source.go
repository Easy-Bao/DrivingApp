package app

import (
	"context"
	"errors"
	"fmt"
	"sync/atomic"
	"time"
)

var ErrPricingStoreUnavailable = errors.New("pricing store is not configured")

type StoredPricing struct {
	Config        PricingConfig
	UpdatedAt     time.Time
	UpdatedByName string
	Customized    bool
}

type PricingStore interface {
	LoadPricing(ctx context.Context) (StoredPricing, bool, error)
	SavePricing(ctx context.Context, config PricingConfig, adminID int, at time.Time) (StoredPricing, error)
}

type PricingSource struct {
	current atomic.Pointer[StoredPricing]
	store   PricingStore
	now     func() time.Time
}

func NewPricingSource(defaults PricingConfig, store PricingStore) *PricingSource {
	source := &PricingSource{store: store, now: time.Now}
	source.current.Store(&StoredPricing{Config: defaults})
	return source
}

func (source *PricingSource) Snapshot() StoredPricing {
	if source == nil {
		return StoredPricing{}
	}
	return *source.current.Load()
}

func (source *PricingSource) Current() PricingConfig {
	return source.Snapshot().Config
}

func (source *PricingSource) CommissionBPS() int64 {
	return source.Current().PlatformCommissionBPS
}

func (source *PricingSource) Refresh(ctx context.Context) error {
	if source == nil || source.store == nil {
		return nil
	}
	stored, found, err := source.store.LoadPricing(ctx)
	if err != nil {
		return fmt.Errorf("load pricing: %w", err)
	}
	if !found {
		return nil
	}
	if err := stored.Config.Validate(); err != nil {
		return fmt.Errorf("stored pricing is invalid: %w", err)
	}
	stored.Customized = true
	source.current.Store(&stored)
	return nil
}

func (source *PricingSource) Update(ctx context.Context, config PricingConfig, adminID int) (StoredPricing, error) {
	if source == nil || source.store == nil {
		return StoredPricing{}, ErrPricingStoreUnavailable
	}
	if err := config.Validate(); err != nil {
		return StoredPricing{}, err
	}
	stored, err := source.store.SavePricing(ctx, config, adminID, source.now().UTC())
	if err != nil {
		return StoredPricing{}, fmt.Errorf("save pricing: %w", err)
	}
	stored.Config = config
	stored.Customized = true
	source.current.Store(&stored)
	return stored, nil
}
