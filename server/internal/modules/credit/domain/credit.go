package domain

import (
	"errors"
	"strconv"
	"time"
)

const (
	WelcomeCredits int64 = 100
	BookingFee     int64 = 5
)

var (
	ErrInsufficientCredits = errors.New("not enough credits to take bookings")
	ErrInvalidEntry        = errors.New("invalid credit entry")
	ErrEntryConflict       = errors.New("credit entry already recorded with different values")
)

type EntryKind string

const (
	EntryWelcome             EntryKind = "welcome"
	EntryBookingFee          EntryKind = "booking_fee"
	EntryTopUp               EntryKind = "top_up"
	EntryCancellationPenalty EntryKind = "cancellation_penalty"
	EntryBookingFeeRefund    EntryKind = "booking_fee_refund"
	EntryPenaltyRefund       EntryKind = "cancellation_penalty_refund"
)

func (kind EntryKind) Valid() bool {
	switch kind {
	case EntryWelcome,
		EntryBookingFee,
		EntryTopUp,
		EntryCancellationPenalty,
		EntryBookingFeeRefund,
		EntryPenaltyRefund:
		return true
	default:
		return false
	}
}

func (kind EntryKind) MayOverdraw() bool {
	return kind == EntryCancellationPenalty
}

type Entry struct {
	ID               int64
	DriverID         int
	Kind             EntryKind
	Amount           int64
	BalanceAfter     int64
	RideID           *int
	TopUpID          *int64
	BookingReference string
	TopUpReference   string
	IdempotencyKey   string
	CreatedAt        time.Time
}

func (entry Entry) Validate() error {
	if entry.DriverID <= 0 || !entry.Kind.Valid() || entry.Amount == 0 || entry.IdempotencyKey == "" {
		return ErrInvalidEntry
	}
	if entry.RideID != nil && *entry.RideID <= 0 {
		return ErrInvalidEntry
	}
	if entry.TopUpID != nil && *entry.TopUpID <= 0 {
		return ErrInvalidEntry
	}
	return nil
}

func (entry Entry) SameAs(other Entry) bool {
	return entry.DriverID == other.DriverID &&
		entry.Kind == other.Kind &&
		entry.Amount == other.Amount &&
		sameReference(entry.RideID, other.RideID) &&
		sameReference(entry.TopUpID, other.TopUpID)
}

func sameReference[T comparable](left, right *T) bool {
	if left == nil || right == nil {
		return left == nil && right == nil
	}
	return *left == *right
}

func NextBalance(balance int64, entry Entry) (int64, error) {
	next := balance + entry.Amount
	if entry.Amount < 0 && next < 0 && !entry.Kind.MayOverdraw() {
		return balance, ErrInsufficientCredits
	}
	return next, nil
}

func CanTakeBookings(balance int64) bool {
	return balance >= BookingFee
}

func WelcomeEntry(driverID int) Entry {
	return Entry{
		DriverID:       driverID,
		Kind:           EntryWelcome,
		Amount:         WelcomeCredits,
		IdempotencyKey: "driver:" + strconv.Itoa(driverID) + ":welcome",
	}
}

func BookingFeeEntry(driverID, rideID int) Entry {
	return Entry{
		DriverID:       driverID,
		Kind:           EntryBookingFee,
		Amount:         -BookingFee,
		RideID:         &rideID,
		IdempotencyKey: BookingFeeKey(rideID),
	}
}

func TopUpEntry(driverID int, topUpID int64, amount int64) Entry {
	return Entry{
		DriverID:       driverID,
		Kind:           EntryTopUp,
		Amount:         amount,
		TopUpID:        &topUpID,
		IdempotencyKey: "top-up:" + strconv.FormatInt(topUpID, 10),
	}
}

type Summary struct {
	Balance         int64
	BookingFee      int64
	CanTakeBookings bool
}

func NewSummary(balance int64) Summary {
	return Summary{
		Balance:         balance,
		BookingFee:      BookingFee,
		CanTakeBookings: CanTakeBookings(balance),
	}
}

const (
	InsufficientCreditsCode    = "insufficient_credits"
	InsufficientCreditsMessage = "Top up your credits to take bookings."
)
