package domain

import "testing"

func TestCancellationPenalizesDriverUnlessSafetyOrPassengerFault(t *testing.T) {
	t.Parallel()

	tests := []struct {
		name         string
		cancellation Cancellation
		penalized    bool
		refunded     bool
	}{
		{name: "driver fault", cancellation: Cancellation{RideID: 3, DriverID: 7, ByDriver: true, Responsibility: "driver_fault"}, penalized: true},
		{name: "awaiting review", cancellation: Cancellation{RideID: 3, DriverID: 7, ByDriver: true, Responsibility: "pending_review"}, penalized: true},
		{name: "no fault", cancellation: Cancellation{RideID: 3, DriverID: 7, ByDriver: true, Responsibility: "no_fault"}, penalized: true},
		{name: "safety", cancellation: Cancellation{RideID: 3, DriverID: 7, ByDriver: true, Responsibility: "safety_related"}},
		{name: "passenger no-show", cancellation: Cancellation{RideID: 3, DriverID: 7, ByDriver: true, Responsibility: "passenger_fault"}, refunded: true},
		{name: "passenger cancels", cancellation: Cancellation{RideID: 3, DriverID: 7, Responsibility: "passenger_fault"}, refunded: true},
		{name: "passenger blames driver", cancellation: Cancellation{RideID: 3, DriverID: 7, Responsibility: "pending_review"}},
		{name: "no driver assigned", cancellation: Cancellation{RideID: 3, ByDriver: true, Responsibility: "passenger_fault"}},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			t.Parallel()
			if got := test.cancellation.PenalizesDriver(); got != test.penalized {
				t.Fatalf("PenalizesDriver() = %t, want %t", got, test.penalized)
			}
			if got := test.cancellation.RefundsBookingFee(); got != test.refunded {
				t.Fatalf("RefundsBookingFee() = %t, want %t", got, test.refunded)
			}
		})
	}
}

func TestCancellationPenaltyMayOverdraw(t *testing.T) {
	t.Parallel()

	penalty := CancellationPenaltyEntry(7, 11)
	if penalty.Amount != -CancellationPenalty || penalty.IdempotencyKey != "ride:11:cancellation-penalty" {
		t.Fatalf("penalty = %+v", penalty)
	}
	next, err := NextBalance(4, penalty)
	if err != nil || next != -6 {
		t.Fatalf("NextBalance(4, penalty) = %d, %v; want -6, nil", next, err)
	}
	if CanTakeBookings(next) {
		t.Fatal("a driver below zero can still take bookings")
	}
}

func TestRefundsReturnTheRecordedCharge(t *testing.T) {
	t.Parallel()

	fee := BookingFeeEntry(7, 11)
	fee.Amount = -4
	refund, ok := BookingFeeRefundEntry(fee)
	if !ok || refund.Kind != EntryBookingFeeRefund || refund.Amount != 4 || refund.DriverID != 7 ||
		*refund.RideID != 11 || refund.IdempotencyKey != "ride:11:booking-fee-refund" {
		t.Fatalf("booking fee refund = %+v, %t", refund, ok)
	}
	waiver, ok := PenaltyRefundEntry(CancellationPenaltyEntry(7, 11))
	if !ok || waiver.Kind != EntryPenaltyRefund || waiver.Amount != CancellationPenalty ||
		waiver.IdempotencyKey != "ride:11:cancellation-penalty-refund" {
		t.Fatalf("penalty refund = %+v, %t", waiver, ok)
	}
	if err := waiver.Validate(); err != nil {
		t.Fatalf("penalty refund is invalid: %v", err)
	}
	if _, ok := PenaltyRefundEntry(fee); ok {
		t.Fatal("a booking fee was treated as a penalty")
	}
	if _, ok := BookingFeeRefundEntry(WelcomeEntry(7)); ok {
		t.Fatal("welcome credits were treated as a booking fee")
	}
}

func TestReviewWaivesPenaltyOnlyWhenDriverIsCleared(t *testing.T) {
	t.Parallel()

	for responsibility, want := range map[string]bool{
		"driver_fault":    false,
		"pending_review":  false,
		"":                false,
		"passenger_fault": true,
		"no_fault":        true,
		"system_fault":    true,
		"safety_related":  true,
	} {
		if got := WaivesPenalty(responsibility); got != want {
			t.Errorf("WaivesPenalty(%q) = %t, want %t", responsibility, got, want)
		}
	}
}
