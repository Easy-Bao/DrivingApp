package domain

import (
	"errors"
	"strings"
	"time"
)

var (
	ErrSettlementNotFound       = errors.New("settlement not found")
	ErrSettlementNotResolvable  = errors.New("settlement does not need a resolution")
	ErrInvalidSettlementView    = errors.New("invalid settlement view")
	ErrInvalidSettlementOutcome = errors.New("invalid settlement resolution")
)

type SettlementView string

const (
	SettlementViewAll       SettlementView = "all"
	SettlementViewAttention SettlementView = "attention"
)

func ParseSettlementView(raw string) (SettlementView, error) {
	switch view := SettlementView(strings.ToLower(strings.TrimSpace(raw))); view {
	case "":
		return SettlementViewAll, nil
	case SettlementViewAll, SettlementViewAttention:
		return view, nil
	default:
		return "", ErrInvalidSettlementView
	}
}

func NewSettlementResolution(rawResolution, rawNote string) (string, string, error) {
	resolution := strings.ToLower(strings.TrimSpace(rawResolution))
	if resolution != "reconciled" && resolution != "waived" {
		return "", "", ErrInvalidSettlementOutcome
	}
	note, err := NewReviewNote(rawNote, MaxSafetyNoteLength)
	if err != nil {
		return "", "", err
	}
	return resolution, note, nil
}

type Settlement struct {
	ID                 int
	RideID             int
	Reference          string
	RideStatus         string
	GrossFare          int64
	CommissionBps      int
	CommissionAmount   int64
	DriverPayoutAmount int64
	PaymentStatus      string
	CashOutcome        string
	CashReceived       int64
	CashChange         int64
	SettledAt          *time.Time
	CreatedAt          time.Time
	CompletedAt        *time.Time
	Driver             TripParty
	PlateNumber        string
	Passenger          TripParty
	Pickup             string
	Dropoff            string
	Resolution         string
	ResolutionNote     string
	ReviewedAt         *time.Time
	ReviewerName       string
}

type WalletLedgerEntry struct {
	ID               int
	DriverID         int
	DriverName       string
	RideID           int
	Reference        string
	Amount           int64
	CommissionAmount int64
	Kind             string
	CreatedAt        time.Time
}

type DriverEarnings struct {
	DriverID          int
	Name              string
	Phone             string
	PlateNumber       string
	AccountStatus     string
	Balance           int64
	BalanceUpdatedAt  *time.Time
	CompletedTrips    int64
	PaidTrips         int64
	GrossPaid         int64
	CommissionPaid    int64
	PayoutPaid        int64
	UnconfirmedTrips  int64
	UnconfirmedAmount int64
	LastTripAt        *time.Time
}

// Drivers without a trip sort last under a fixed time, which must match the earnings query.
func (earnings DriverEarnings) ListCursor() ListCursor {
	at := time.Unix(1, 0)
	if earnings.LastTripAt != nil {
		at = *earnings.LastTripAt
	}
	return ListCursor{At: at, ID: int64(earnings.DriverID)}
}
