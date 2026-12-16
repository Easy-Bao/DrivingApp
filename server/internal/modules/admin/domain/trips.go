package domain

import (
	"errors"
	"strings"
	"time"
)

var (
	ErrTripNotFound          = errors.New("trip not found")
	ErrInvalidTripView       = errors.New("invalid trip view")
	ErrInvalidBidSessionView = errors.New("invalid bid session view")
)

type TripView string

const (
	TripViewAll           TripView = "all"
	TripViewActive        TripView = "active"
	TripViewCancelled     TripView = "cancelled"
	TripViewPendingReview TripView = "pending_review"
)

func ParseTripView(raw string) (TripView, error) {
	switch view := TripView(strings.ToLower(strings.TrimSpace(raw))); view {
	case "":
		return TripViewAll, nil
	case TripViewAll, TripViewActive, TripViewCancelled, TripViewPendingReview:
		return view, nil
	default:
		return "", ErrInvalidTripView
	}
}

type BidSessionView string

const (
	BidSessionViewAll  BidSessionView = "all"
	BidSessionViewOpen BidSessionView = "open"
)

func ParseBidSessionView(raw string) (BidSessionView, error) {
	switch view := BidSessionView(strings.ToLower(strings.TrimSpace(raw))); view {
	case "":
		return BidSessionViewAll, nil
	case BidSessionViewAll, BidSessionViewOpen:
		return view, nil
	default:
		return "", ErrInvalidBidSessionView
	}
}

type Coordinate struct {
	Latitude  float64
	Longitude float64
}

type TripPlace struct {
	Name  string
	Point *Coordinate
}

type TripParty struct {
	ID    int
	Name  string
	Phone string
}

type TripCancellation struct {
	Reason         string
	Responsibility string
	Details        string
	CancelledBy    string
	Review         *CancellationReview
}

type Trip struct {
	ID              int
	Reference       string
	Status          string
	Fare            int64
	RideType        string
	PaymentMethod   string
	Pickup          TripPlace
	Dropoff         TripPlace
	DistanceKm      *float64
	DurationMinutes *float64
	RequestedAt     time.Time
	CompletedAt     *time.Time
	Passenger       TripParty
	Driver          *TripParty
	VehicleType     string
	PlateNumber     string
	Cancellation    *TripCancellation
}

type TripEvent struct {
	ID             int64
	Type           string
	FromStatus     string
	ToStatus       string
	Reason         string
	Responsibility string
	Details        string
	At             time.Time
	ActorName      string
	ActorRole      string
}

type TripDetail struct {
	Trip
	Events []TripEvent
}

type BidOffer struct {
	ID          int
	DriverID    int
	DriverName  string
	PlateNumber string
	VehicleType string
	Fare        int64
	Status      string
	CreatedAt   time.Time
}

type BidSession struct {
	ID               int
	Reference        string
	Status           string
	RideType         string
	Pickup           string
	Dropoff          string
	Note             string
	DistanceKm       float64
	DurationMinutes  float64
	OfferedFare      int64
	FareDiscount     string
	ExpiresAt        time.Time
	CreatedAt        time.Time
	Passenger        TripParty
	TargetDriver     *TripParty
	AcceptedDriverID int
	Offers           []BidOffer
}
