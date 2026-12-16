package app

import (
	"context"
	"errors"
	"testing"
	"time"
)

type pricingStoreStub struct {
	stored  StoredPricing
	found   bool
	loadErr error
	saved   []PricingConfig
}

func (stub *pricingStoreStub) LoadPricing(context.Context) (StoredPricing, bool, error) {
	return stub.stored, stub.found, stub.loadErr
}

func (stub *pricingStoreStub) SavePricing(_ context.Context, config PricingConfig, _ int, at time.Time) (StoredPricing, error) {
	stub.saved = append(stub.saved, config)
	stub.stored = StoredPricing{Config: config, UpdatedAt: at, UpdatedByName: "Ops Admin"}
	stub.found = true
	return stub.stored, nil
}

func testPricing() PricingConfig {
	return PricingConfig{
		BaseFareAmount:        2000,
		BaseDistanceKm:        1,
		PerKilometerAmount:    300,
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

func TestPricingSourceLoadsSavesAndKeepsValidPricing(t *testing.T) {
	store := &pricingStoreStub{}
	source := NewPricingSource(testPricing(), store)
	if err := source.Refresh(context.Background()); err != nil || source.Snapshot().Customized {
		t.Fatalf("refresh without a row = %v, %+v", err, source.Snapshot())
	}

	raised := testPricing()
	raised.BaseFareAmount = 2500
	raised.PlatformCommissionBPS = 1000
	stored, err := source.Update(context.Background(), raised, 9)
	if err != nil || !stored.Customized || stored.UpdatedByName != "Ops Admin" {
		t.Fatalf("update = %+v, %v", stored, err)
	}
	if source.CommissionBPS() != 1000 || source.Current().FareAmount(FareQuery{DistanceKm: 1}) != 2500 {
		t.Fatalf("current = %+v", source.Current())
	}

	invalid := testPricing()
	invalid.BaseFareAmount = 0
	if _, err := source.Update(context.Background(), invalid, 9); err == nil {
		t.Fatal("invalid pricing was accepted")
	}
	if len(store.saved) != 1 {
		t.Fatalf("saved = %d", len(store.saved))
	}

	store.stored.Config.BaseFareAmount = -1
	if err := source.Refresh(context.Background()); err == nil || source.Current().BaseFareAmount != 2500 {
		t.Fatalf("invalid stored pricing replaced current: %v %+v", err, source.Current())
	}
	store.loadErr = errors.New("offline")
	if err := source.Refresh(context.Background()); err == nil || source.CommissionBPS() != 1000 {
		t.Fatalf("load error = %v", err)
	}
}

func TestPricingSourceWithoutStoreRefusesUpdates(t *testing.T) {
	source := NewPricingSource(testPricing(), nil)
	if err := source.Refresh(context.Background()); err != nil {
		t.Fatal(err)
	}
	if _, err := source.Update(context.Background(), testPricing(), 1); !errors.Is(err, ErrPricingStoreUnavailable) {
		t.Fatalf("update without store = %v", err)
	}
}
