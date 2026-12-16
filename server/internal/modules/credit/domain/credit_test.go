package domain

import (
	"errors"
	"testing"
)

func TestNextBalanceRefusesBookingFeeBelowZero(t *testing.T) {
	t.Parallel()

	fee := BookingFeeEntry(7, 11)
	if _, err := NextBalance(4, fee); !errors.Is(err, ErrInsufficientCredits) {
		t.Fatalf("NextBalance(4, fee) error = %v, want ErrInsufficientCredits", err)
	}
	next, err := NextBalance(5, fee)
	if err != nil || next != 0 {
		t.Fatalf("NextBalance(5, fee) = %d, %v; want 0, nil", next, err)
	}
}

func TestNextBalanceAddsWelcomeCredits(t *testing.T) {
	t.Parallel()

	next, err := NextBalance(0, WelcomeEntry(7))
	if err != nil || next != WelcomeCredits {
		t.Fatalf("NextBalance(0, welcome) = %d, %v; want %d, nil", next, err, WelcomeCredits)
	}
}

func TestEntriesUseStableIdempotencyKeys(t *testing.T) {
	t.Parallel()

	if key := WelcomeEntry(7).IdempotencyKey; key != "driver:7:welcome" {
		t.Fatalf("welcome key = %q", key)
	}
	if key := BookingFeeEntry(7, 11).IdempotencyKey; key != "ride:11:booking-fee" {
		t.Fatalf("booking fee key = %q", key)
	}
}

func TestEntryValidate(t *testing.T) {
	t.Parallel()

	zeroRide := 0
	tests := []struct {
		name  string
		entry Entry
		valid bool
	}{
		{name: "welcome", entry: WelcomeEntry(7), valid: true},
		{name: "booking fee", entry: BookingFeeEntry(7, 11), valid: true},
		{name: "missing driver", entry: WelcomeEntry(0)},
		{name: "unknown kind", entry: Entry{DriverID: 7, Kind: "bonus", Amount: 1, IdempotencyKey: "k"}},
		{name: "zero amount", entry: Entry{DriverID: 7, Kind: EntryWelcome, IdempotencyKey: "k"}},
		{name: "missing key", entry: Entry{DriverID: 7, Kind: EntryWelcome, Amount: 1}},
		{name: "invalid ride", entry: Entry{DriverID: 7, Kind: EntryBookingFee, Amount: -5, RideID: &zeroRide, IdempotencyKey: "k"}},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			t.Parallel()
			err := test.entry.Validate()
			if test.valid && err != nil {
				t.Fatalf("Validate() = %v, want nil", err)
			}
			if !test.valid && !errors.Is(err, ErrInvalidEntry) {
				t.Fatalf("Validate() = %v, want ErrInvalidEntry", err)
			}
		})
	}
}

func TestSameAsComparesRideAndAmount(t *testing.T) {
	t.Parallel()

	if !BookingFeeEntry(7, 11).SameAs(BookingFeeEntry(7, 11)) {
		t.Fatal("identical booking fees should match")
	}
	if BookingFeeEntry(7, 11).SameAs(BookingFeeEntry(7, 12)) {
		t.Fatal("booking fees for different rides should not match")
	}
	if WelcomeEntry(7).SameAs(BookingFeeEntry(7, 11)) {
		t.Fatal("different kinds should not match")
	}
}

func TestSummaryReportsWhetherBookingsAreAllowed(t *testing.T) {
	t.Parallel()

	if NewSummary(4).CanTakeBookings {
		t.Fatal("4 credits should not cover the booking fee")
	}
	if summary := NewSummary(5); !summary.CanTakeBookings || summary.BookingFee != BookingFee {
		t.Fatalf("summary = %+v", summary)
	}
}
