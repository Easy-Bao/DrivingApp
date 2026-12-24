package http

import (
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

type BidSessionResponse struct {
	ID               int    `json:"id"`
	BookingReference string `json:"booking_reference,omitempty"`
	RideID           *int   `json:"ride_id,omitempty"`
	PassengerID      int    `json:"passenger_id"`

	PickupLatitude    float64            `json:"pickup_latitude"`
	PickupLongitude   float64            `json:"pickup_longitude"`
	PickupName        string             `json:"pickup_name"`
	DropoffLatitude   float64            `json:"dropoff_latitude"`
	DropoffLongitude  float64            `json:"dropoff_longitude"`
	DropoffName       string             `json:"dropoff_name"`
	PassengerNote     string             `json:"passenger_note,omitempty"`
	DistanceKm        float64            `json:"distance_km"`
	DurationMinutes   float64            `json:"duration_minutes"`
	OfferedFareAmount int64              `json:"offered_fare"`
	CustomFareAmount  *int64             `json:"custom_fare,omitempty"`
	FareDiscount      string             `json:"fare_discount,omitempty"`
	PaymentMethod     string             `json:"payment_method,omitempty"`
	PassengerCount    int                `json:"passenger_count,omitempty"`
	Status            string             `json:"status"`
	TargetDriverID    *int               `json:"target_driver_id,omitempty"`
	AcceptedDriverID  *int               `json:"accepted_driver_id,omitempty"`
	ExpiresAt         time.Time          `json:"expires_at"`
	CreatedAt         time.Time          `json:"created_at"`
	Offers            []BidOfferResponse `json:"offers,omitempty"`
}

type BidOfferResponse struct {
	ID                 int64     `json:"id"`
	SessionID          int       `json:"session_id"`
	DriverID           int       `json:"driver_id"`
	DriverName         string    `json:"driver_name,omitempty"`
	PlateNumber        string    `json:"plate_number,omitempty"`
	VehicleType        string    `json:"vehicle_type,omitempty"`
	ProposedFareAmount int64     `json:"proposed_fare"`
	Status             string    `json:"status"`
	CreatedAt          time.Time `json:"created_at"`
}

type AcceptedOfferResponse struct {
	Session BidSessionResponse `json:"session"`
	Offer   BidOfferResponse   `json:"offer"`
	Ride    RideResponse       `json:"ride"`
	RideID  int                `json:"ride_id"`
}

type RideResponse struct {
	ID               int    `json:"id"`
	BookingReference string `json:"booking_reference,omitempty"`
	PassengerID      int    `json:"passenger_id"`
	DriverID         *int   `json:"driver_id,omitempty"`
	Status           string `json:"status"`
	FareAmount       int64  `json:"fare_amount"`

	PickupLatitude             float64 `json:"pickup_latitude,omitempty"`
	PickupLongitude            float64 `json:"pickup_longitude,omitempty"`
	PickupName                 string  `json:"pickup_name,omitempty"`
	DropoffLatitude            float64 `json:"dropoff_latitude,omitempty"`
	DropoffLongitude           float64 `json:"dropoff_longitude,omitempty"`
	DropoffName                string  `json:"dropoff_name,omitempty"`
	DistanceKm                 float64 `json:"distance_km,omitempty"`
	DurationMinutes            float64 `json:"duration_minutes,omitempty"`
	DriverName                 string  `json:"driver_name,omitempty"`
	VehicleType                string  `json:"vehicle_type,omitempty"`
	PlateNumber                string  `json:"plate_number,omitempty"`
	DriverRating               float64 `json:"driver_rating,omitempty"`
	PassengerName              string  `json:"passenger_name,omitempty"`
	PassengerPhone             string  `json:"passenger_phone,omitempty"`
	PassengerRating            float64 `json:"passenger_rating,omitempty"`
	PassengerFeedback          string  `json:"passenger_feedback,omitempty"`
	CreatedAt                  *string `json:"created_at,omitempty"`
	CompletedAt                *string `json:"completed_at,omitempty"`
	ArrivedAt                  *string `json:"arrived_at,omitempty"`
	WaitingUntil               *string `json:"waiting_until,omitempty"`
	PaymentStatus              string  `json:"payment_status"`
	CashReceivedAmount         int64   `json:"cash_received_amount"`
	CashChangeAmount           int64   `json:"cash_change_amount"`
	CashOutcome                string  `json:"cash_outcome"`
	CashSettled                bool    `json:"cash_settled"`
	CancelledBy                *int    `json:"cancelled_by,omitempty"`
	CancellationReason         string  `json:"cancellation_reason,omitempty"`
	CancellationResponsibility string  `json:"cancellation_responsibility,omitempty"`
	CancellationDetails        string  `json:"cancellation_details,omitempty"`
	CommissionBPS              *int64  `json:"commission_bps,omitempty"`
	CommissionAmount           int64   `json:"commission_amount"`
	DriverPayoutAmount         int64   `json:"driver_payout_amount"`
	PaymentMethod              string  `json:"payment_method,omitempty"`
	PassengerCount             int     `json:"passenger_count,omitempty"`
}

func newRideResponse(ride ridedomain.Ride) RideResponse {
	return RideResponse{
		ID:               ride.ID,
		BookingReference: ride.BookingReference,
		PassengerID:      ride.PassengerID,
		DriverID:         ride.DriverID,
		Status:           ride.Status,
		FareAmount:       ride.FareAmount,

		PickupLatitude:             ride.PickupLatitude,
		PickupLongitude:            ride.PickupLongitude,
		PickupName:                 ride.PickupName,
		DropoffLatitude:            ride.DropoffLatitude,
		DropoffLongitude:           ride.DropoffLongitude,
		DropoffName:                ride.DropoffName,
		DistanceKm:                 ride.DistanceKm,
		DurationMinutes:            ride.DurationMinutes,
		DriverName:                 ride.DriverName,
		VehicleType:                ride.VehicleType,
		PlateNumber:                ride.PlateNumber,
		DriverRating:               ride.DriverRating,
		PassengerName:              ride.PassengerName,
		PassengerPhone:             ride.PassengerPhone,
		PassengerRating:            ride.PassengerRating,
		PassengerFeedback:          ride.PassengerFeedback,
		CreatedAt:                  ride.CreatedAt,
		CompletedAt:                ride.CompletedAt,
		ArrivedAt:                  ride.ArrivedAt,
		WaitingUntil:               ride.WaitingUntil,
		PaymentStatus:              ride.PaymentStatus,
		CashReceivedAmount:         ride.CashReceivedAmount,
		CashChangeAmount:           ride.CashChangeAmount,
		CashOutcome:                ride.CashOutcome,
		CashSettled:                ride.CashSettled,
		CancelledBy:                ride.CancelledBy,
		CancellationReason:         ride.CancellationReason,
		CancellationResponsibility: ride.CancellationResponsibility,
		CancellationDetails:        ride.CancellationDetails,
		CommissionBPS:              ride.CommissionBPS,
		CommissionAmount:           ride.CommissionAmount,
		DriverPayoutAmount:         ride.DriverPayoutAmount,
		PaymentMethod:              string(ride.PaymentMethod),
		PassengerCount:             ride.PassengerCount,
	}
}

func NewBidSessionResponse(session domain.BidSession) BidSessionResponse {
	return BidSessionResponse{
		ID:               session.ID,
		BookingReference: session.BookingReference,
		RideID:           session.RideID,
		PassengerID:      session.PassengerID,

		PickupLatitude:    session.PickupLatitude,
		PickupLongitude:   session.PickupLongitude,
		PickupName:        session.PickupName,
		DropoffLatitude:   session.DropoffLatitude,
		DropoffLongitude:  session.DropoffLongitude,
		DropoffName:       session.DropoffName,
		PassengerNote:     session.PassengerNote,
		DistanceKm:        session.DistanceKm,
		DurationMinutes:   session.DurationMinutes,
		OfferedFareAmount: session.OfferedFareAmount,
		CustomFareAmount:  session.CustomFareAmount,
		FareDiscount:      string(session.FareDiscount),
		PaymentMethod:     string(session.PaymentMethod),
		PassengerCount:    session.PassengerCount,
		Status:            session.Status,
		TargetDriverID:    session.TargetDriverID,
		AcceptedDriverID:  session.AcceptedDriverID,
		ExpiresAt:         session.ExpiresAt,
		CreatedAt:         session.CreatedAt,
		Offers:            NewBidOfferResponses(session.Offers),
	}
}

func NewBidSessionResponses(sessions []domain.BidSession) []BidSessionResponse {
	if sessions == nil {
		return nil
	}

	responses := make([]BidSessionResponse, 0, len(sessions))
	for _, session := range sessions {
		responses = append(responses, NewBidSessionResponse(session))
	}
	return responses
}

func NewBidOfferResponse(offer domain.BidOffer) BidOfferResponse {
	return BidOfferResponse{
		ID:                 offer.ID,
		SessionID:          offer.SessionID,
		DriverID:           offer.DriverID,
		DriverName:         offer.DriverName,
		PlateNumber:        offer.PlateNumber,
		VehicleType:        offer.VehicleType,
		ProposedFareAmount: offer.ProposedFareAmount,
		Status:             offer.Status,
		CreatedAt:          offer.CreatedAt,
	}
}

func NewBidOfferResponses(offers []domain.BidOffer) []BidOfferResponse {
	if offers == nil {
		return nil
	}

	responses := make([]BidOfferResponse, 0, len(offers))
	for _, offer := range offers {
		responses = append(responses, NewBidOfferResponse(offer))
	}
	return responses
}

type OnlineDriverResponse struct {
	ID                    int     `json:"id"`
	UserID                int     `json:"user_id"`
	Name                  string  `json:"name"`
	VehicleType           string  `json:"vehicle_type"`
	PlateNumber           string  `json:"plate_number"`
	Rating                float64 `json:"rating"`
	OnboardPassengerCount int     `json:"onboard_passenger_count"`
}

type PublicDriverSummaryResponse struct {
	ID          int     `json:"id"`
	Name        string  `json:"name"`
	VehicleType string  `json:"vehicle_type"`
	Rating      float64 `json:"rating"`
}

func NewOnlineDriverResponses(drivers []domain.OnlineDriver) []OnlineDriverResponse {
	if drivers == nil {
		return nil
	}

	responses := make([]OnlineDriverResponse, 0, len(drivers))
	for _, driver := range drivers {
		responses = append(responses, OnlineDriverResponse{
			ID:                    driver.ID,
			UserID:                driver.UserID,
			Name:                  driver.Name,
			VehicleType:           driver.VehicleType,
			PlateNumber:           driver.PlateNumber,
			Rating:                driver.Rating,
			OnboardPassengerCount: driver.OnboardPassengerCount,
		})
	}
	return responses
}

func NewPublicDriverSummaryResponses(
	drivers []domain.PublicDriverSummary,
) []PublicDriverSummaryResponse {
	if drivers == nil {
		return nil
	}

	responses := make([]PublicDriverSummaryResponse, 0, len(drivers))
	for _, driver := range drivers {
		responses = append(responses, PublicDriverSummaryResponse{
			ID:          driver.ID,
			Name:        driver.Name,
			VehicleType: driver.VehicleType,
			Rating:      driver.Rating,
		})
	}
	return responses
}
