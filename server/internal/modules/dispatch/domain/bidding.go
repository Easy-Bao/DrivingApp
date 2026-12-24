package domain

import (
	"errors"
	"time"
	"unicode/utf8"

	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

var (
	ErrUnauthorizedSession = errors.New("you are not a participant in this booking")
	ErrInvalidFareOffer    = errors.New("offer must not be lower than the calculated minimum fare")
	ErrRequestTextTooLong  = errors.New("ride request text is too long")
	ErrDriverUnavailable   = errors.New("driver is unavailable")
	ErrDuplicateBid        = errors.New("driver already submitted a bid for this ride")
	ErrSessionClosed       = errors.New("ride request is no longer open")
	ErrSessionNotFound     = errors.New("bid session not found")
	ErrOfferNotFound       = errors.New("offer not found")
)

type ExpiredBidSession struct {
	ID             int
	PassengerID    int
	TargetDriverID int
	OfferDriverIDs []int
}

type BidSession struct {
	ID               int
	BookingReference string `json:"booking_reference"`
	RideID           *int
	PassengerID      int

	PickupLatitude    float64
	PickupLongitude   float64
	PickupName        string
	DropoffLatitude   float64
	DropoffLongitude  float64
	DropoffName       string
	PassengerNote     string
	DistanceKm        float64
	DurationMinutes   float64
	OfferedFareAmount int64
	CustomFareAmount  *int64
	FareDiscount      ridedomain.FareDiscount
	PaymentMethod     ridedomain.PaymentMethod
	PassengerCount    int
	Status            string
	TargetDriverID    *int
	AcceptedDriverID  *int
	ExpiresAt         time.Time
	CreatedAt         time.Time
	Offers            []BidOffer
}

type BidOffer struct {
	ID                 int64
	SessionID          int
	DriverID           int
	DriverName         string
	PlateNumber        string
	VehicleType        string
	ProposedFareAmount int64
	Status             string
	CreatedAt          time.Time
}

type BidOfferWithdrawal struct {
	Session BidSession
	Offer   BidOffer
}

const (
	MaxPlaceNameRunes     = 255
	MaxPassengerNoteRunes = 500
)

func ValidateRequestText(pickupName, dropoffName, passengerNote string) error {
	if utf8.RuneCountInString(pickupName) > MaxPlaceNameRunes ||
		utf8.RuneCountInString(dropoffName) > MaxPlaceNameRunes ||
		utf8.RuneCountInString(passengerNote) > MaxPassengerNoteRunes {
		return ErrRequestTextTooLong
	}
	return nil
}
