package postgres

import (
	"errors"
	"math"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func TestApplyEntryValidationGuards(t *testing.T) {
	t.Parallel()

	t.Run("requires queries", func(t *testing.T) {
		t.Parallel()

		if _, err := ApplyEntry(t.Context(), nil, domain.WelcomeEntry(1)); err == nil {
			t.Fatal("ApplyEntry(nil queries) error = nil, want error")
		}
	})

	t.Run("rejects invalid domain entry before querying", func(t *testing.T) {
		t.Parallel()

		_, err := ApplyEntry(t.Context(), &databasepostgres.Queries{}, domain.Entry{
			DriverID: 0,
			Kind:     domain.EntryWelcome,
			Amount:   100,
		})
		if !errors.Is(err, domain.ErrInvalidEntry) {
			t.Fatalf("ApplyEntry(invalid) error = %v, want ErrInvalidEntry", err)
		}
	})

	if math.MaxInt > math.MaxInt32 {
		t.Run("rejects int32 overflow in driver and ride ids before querying", func(t *testing.T) {
			t.Parallel()

			overflowID := math.MaxInt32 + 1
			if _, err := ApplyEntry(t.Context(), &databasepostgres.Queries{}, domain.WelcomeEntry(overflowID)); err == nil {
				t.Fatal("ApplyEntry(overflow driverID) error = nil, want error")
			}
			if _, err := ApplyEntry(t.Context(), &databasepostgres.Queries{}, domain.BookingFeeEntry(1, overflowID)); err == nil {
				t.Fatal("ApplyEntry(overflow rideID) error = nil, want error")
			}
		})
	}
}

func TestRequireBookingBalanceGuards(t *testing.T) {
	t.Parallel()

	if err := RequireBookingBalance(t.Context(), nil, 1); err == nil {
		t.Fatal("RequireBookingBalance(nil queries) error = nil, want error")
	}
	if err := RequireBookingBalance(t.Context(), &databasepostgres.Queries{}, 0); err == nil {
		t.Fatal("RequireBookingBalance(0) error = nil, want error")
	}
	if err := RequireBookingBalance(t.Context(), &databasepostgres.Queries{}, -5); err == nil {
		t.Fatal("RequireBookingBalance(-5) error = nil, want error")
	}
	if math.MaxInt > math.MaxInt32 {
		if err := RequireBookingBalance(t.Context(), &databasepostgres.Queries{}, math.MaxInt32+1); err == nil {
			t.Fatal("RequireBookingBalance(overflow) error = nil, want error")
		}
	}
}

func TestSettleCancellationAndReviewGuards(t *testing.T) {
	t.Parallel()

	t.Run("nil queries fail closed", func(t *testing.T) {
		t.Parallel()

		if err := SettleCancellation(t.Context(), nil, domain.Cancellation{}); err == nil {
			t.Fatal("SettleCancellation(nil queries) error = nil, want error")
		}
		if err := SettleCancellationReview(t.Context(), nil, 1, "driver_fault"); err == nil {
			t.Fatal("SettleCancellationReview(nil queries) error = nil, want error")
		}
	})

	t.Run("no-op cancellation skips database queries", func(t *testing.T) {
		t.Parallel()

		cases := []domain.Cancellation{
			{RideID: 10, DriverID: 0, ByDriver: true, Responsibility: "driver_fault"},
			{RideID: 10, DriverID: 5, ByDriver: false, Responsibility: "no_fault"},
			{RideID: 10, DriverID: 5, ByDriver: true, Responsibility: "safety_related"},
		}
		for _, cancellation := range cases {
			if err := SettleCancellation(t.Context(), &databasepostgres.Queries{}, cancellation); err != nil {
				t.Fatalf("SettleCancellation(%+v) error = %v, want nil", cancellation, err)
			}
		}
	})

	t.Run("non-waiving non-refunding review skips database queries", func(t *testing.T) {
		t.Parallel()

		for _, responsibility := range []string{"", "driver_fault", "pending_review"} {
			if err := SettleCancellationReview(t.Context(), &databasepostgres.Queries{}, 10, responsibility); err != nil {
				t.Fatalf("SettleCancellationReview(%q) error = %v, want nil", responsibility, err)
			}
		}
	})
}
