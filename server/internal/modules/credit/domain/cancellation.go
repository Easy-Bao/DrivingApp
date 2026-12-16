package domain

import "strconv"

const CancellationPenalty int64 = 10

const (
	responsibilityPassengerFault = "passenger_fault"
	responsibilityDriverFault    = "driver_fault"
	responsibilitySafetyRelated  = "safety_related"
	responsibilityPendingReview  = "pending_review"
)

type Cancellation struct {
	RideID         int
	DriverID       int
	ByDriver       bool
	Responsibility string
}

func (cancellation Cancellation) PenalizesDriver() bool {
	if cancellation.DriverID <= 0 || !cancellation.ByDriver {
		return false
	}
	switch cancellation.Responsibility {
	case responsibilitySafetyRelated, responsibilityPassengerFault:
		return false
	default:
		return true
	}
}

func (cancellation Cancellation) RefundsBookingFee() bool {
	return cancellation.DriverID > 0 && RefundsBookingFee(cancellation.Responsibility)
}

func RefundsBookingFee(responsibility string) bool {
	return responsibility == responsibilityPassengerFault
}

func WaivesPenalty(responsibility string) bool {
	switch responsibility {
	case "", responsibilityDriverFault, responsibilityPendingReview:
		return false
	default:
		return true
	}
}

func BookingFeeKey(rideID int) string {
	return rideKey(rideID, "booking-fee")
}

func CancellationPenaltyKey(rideID int) string {
	return rideKey(rideID, "cancellation-penalty")
}

func CancellationPenaltyEntry(driverID, rideID int) Entry {
	return Entry{
		DriverID:       driverID,
		Kind:           EntryCancellationPenalty,
		Amount:         -CancellationPenalty,
		RideID:         &rideID,
		IdempotencyKey: CancellationPenaltyKey(rideID),
	}
}

func BookingFeeRefundEntry(fee Entry) (Entry, bool) {
	return refundOf(fee, EntryBookingFee, EntryBookingFeeRefund, "booking-fee-refund")
}

func PenaltyRefundEntry(penalty Entry) (Entry, bool) {
	return refundOf(penalty, EntryCancellationPenalty, EntryPenaltyRefund, "cancellation-penalty-refund")
}

func refundOf(charge Entry, chargeKind, refundKind EntryKind, suffix string) (Entry, bool) {
	if charge.Kind != chargeKind || charge.Amount >= 0 || charge.RideID == nil || charge.DriverID <= 0 {
		return Entry{}, false
	}
	rideID := *charge.RideID
	return Entry{
		DriverID:       charge.DriverID,
		Kind:           refundKind,
		Amount:         -charge.Amount,
		RideID:         &rideID,
		IdempotencyKey: rideKey(rideID, suffix),
	}, true
}

func rideKey(rideID int, suffix string) string {
	return "ride:" + strconv.Itoa(rideID) + ":" + suffix
}
