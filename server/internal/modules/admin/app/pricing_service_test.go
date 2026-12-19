package app_test

import (
	"context"
	"errors"
	"math"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubPricingManager struct {
	settings      domain.PricingSettings
	err           error
	updateCalls   int
	gotUpdate     domain.PricingUpdate
	gotAdminID    int
	updatedResult domain.PricingSettings
}

func (stub *stubPricingManager) Pricing(context.Context) (domain.PricingSettings, error) {
	if stub.err != nil {
		return domain.PricingSettings{}, stub.err
	}
	return stub.settings, nil
}

func (stub *stubPricingManager) UpdatePricing(
	_ context.Context,
	update domain.PricingUpdate,
	adminID int,
) (domain.PricingSettings, error) {
	stub.updateCalls++
	stub.gotUpdate = update
	stub.gotAdminID = adminID
	if stub.err != nil {
		return domain.PricingSettings{}, stub.err
	}
	return stub.updatedResult, nil
}

func TestPricingServiceOperationalAndSettings(t *testing.T) {
	t.Parallel()

	t.Run("nil service returns zero operational and ErrPricingUnavailable", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.PricingService
		if got := nilService.Operational(); got != (domain.OperationalSettings{}) {
			t.Fatalf("nil Operational() = %+v, want zero", got)
		}
		if _, _, err := nilService.Settings(t.Context()); !errors.Is(err, domain.ErrPricingUnavailable) {
			t.Fatalf("nil Settings() error = %v, want ErrPricingUnavailable", err)
		}
		if _, _, err := adminapp.NewPricingService(nil, domain.OperationalSettings{}).Settings(t.Context()); !errors.Is(err, domain.ErrPricingUnavailable) {
			t.Fatalf("PricingService(nil).Settings() error = %v, want ErrPricingUnavailable", err)
		}
	})

	t.Run("returns operational and stored pricing settings", func(t *testing.T) {
		t.Parallel()

		operational := domain.OperationalSettings{
			PassengerWait:        5 * time.Minute,
			DriverLocationMaxAge: 45 * time.Second,
			ArrivalRadiusMeters:  120,
			BidSessionDuration:   2 * time.Minute,
			ReportingTimezone:    "Asia/Manila",
		}
		stored := domain.PricingSettings{
			BaseFare:      5000,
			PerKilometer:  1500,
			CommissionBPS: 1000,
			Customized:    true,
		}
		service := adminapp.NewPricingService(&stubPricingManager{settings: stored}, operational)

		if gotOp := service.Operational(); gotOp != operational {
			t.Fatalf("Operational() = %+v, want %+v", gotOp, operational)
		}
		gotPricing, gotOp, err := service.Settings(t.Context())
		if err != nil {
			t.Fatalf("Settings() error = %v", err)
		}
		if gotPricing != stored || gotOp != operational {
			t.Fatalf("Settings() = (%+v, %+v), want (%+v, %+v)", gotPricing, gotOp, stored, operational)
		}
	})

	t.Run("wraps manager error", func(t *testing.T) {
		t.Parallel()

		boom := errors.New("pricing read failed")
		service := adminapp.NewPricingService(&stubPricingManager{err: boom}, domain.OperationalSettings{})
		if _, _, err := service.Settings(t.Context()); !errors.Is(err, boom) {
			t.Fatalf("Settings() error = %v, want %v", err, boom)
		}
	})
}

func TestPricingServiceUpdate(t *testing.T) {
	t.Parallel()

	validUpdate := domain.PricingUpdate{
		BaseFare:         5000,
		BaseDistanceKm:   2,
		PerKilometer:     1500,
		PerMinute:        200,
		AirportSurcharge: 1000,
		FareDiscount:     500,
		CommissionBPS:    1200,
	}

	t.Run("nil service or nil manager returns ErrPricingUnavailable", func(t *testing.T) {
		t.Parallel()

		var nilService *adminapp.PricingService
		if _, err := nilService.Update(t.Context(), validUpdate, 1); !errors.Is(err, domain.ErrPricingUnavailable) {
			t.Fatalf("nil Update() error = %v, want ErrPricingUnavailable", err)
		}
		if _, err := adminapp.NewPricingService(nil, domain.OperationalSettings{}).Update(t.Context(), validUpdate, 1); !errors.Is(err, domain.ErrPricingUnavailable) {
			t.Fatalf("PricingService(nil).Update() error = %v, want ErrPricingUnavailable", err)
		}
	})

	t.Run("rejects invalid updates without calling manager", func(t *testing.T) {
		t.Parallel()

		cases := []struct {
			name   string
			mutate func(*domain.PricingUpdate)
		}{
			{name: "zero base fare", mutate: func(u *domain.PricingUpdate) { u.BaseFare = 0 }},
			{name: "discount equals base fare", mutate: func(u *domain.PricingUpdate) { u.FareDiscount = u.BaseFare }},
			{name: "NaN distance", mutate: func(u *domain.PricingUpdate) { u.BaseDistanceKm = math.NaN() }},
			{name: "excess commission", mutate: func(u *domain.PricingUpdate) { u.CommissionBPS = domain.MaxCommissionBPS + 1 }},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				t.Parallel()

				update := validUpdate
				tc.mutate(&update)
				manager := &stubPricingManager{}
				_, err := adminapp.NewPricingService(manager, domain.OperationalSettings{}).Update(t.Context(), update, 4)
				if _, ok := errors.AsType[domain.PricingError](err); !ok {
					t.Fatalf("Update() error = %v, want domain.PricingError", err)
				}
				if manager.updateCalls != 0 {
					t.Fatalf("manager.UpdatePricing called %d times, want 0", manager.updateCalls)
				}
			})
		}
	})

	t.Run("delegates valid update and returns persisted settings", func(t *testing.T) {
		t.Parallel()

		want := domain.PricingSettings{PricingUpdate: validUpdate, Customized: true, UpdatedByName: "Ada"}
		manager := &stubPricingManager{updatedResult: want}
		got, err := adminapp.NewPricingService(manager, domain.OperationalSettings{}).Update(t.Context(), validUpdate, 42)
		if err != nil {
			t.Fatalf("Update() error = %v", err)
		}
		if manager.updateCalls != 1 || manager.gotUpdate != validUpdate || manager.gotAdminID != 42 {
			t.Fatalf("manager received (%d calls, %+v, admin=%d)", manager.updateCalls, manager.gotUpdate, manager.gotAdminID)
		}
		if got != want {
			t.Fatalf("Update() = %+v, want %+v", got, want)
		}
	})
}
