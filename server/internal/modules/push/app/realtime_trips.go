package app

import (
	"encoding/json"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const (
	_offerTTL      = time.Minute
	_rideUpdateTTL = 10 * time.Minute
	_rideResultTTL = time.Hour

	_passengerNoShow = "passenger_no_show"
)

type offerPayload struct {
	ID          int64  `json:"id"`
	SessionID   int    `json:"session_id"`
	ProposedFee int64  `json:"proposed_fare"`
	Status      string `json:"status"`
}

type offerUpdateEnvelope struct {
	Session *sessionPayload `json:"session"`
	Offer   *offerPayload   `json:"offer"`
	Reason  string          `json:"reason"`
}

type ridePayload struct {
	ID          int    `json:"id"`
	PassengerID int    `json:"passenger_id"`
	DriverID    *int   `json:"driver_id"`
	Status      string `json:"status"`
	FareAmount  int64  `json:"fare_amount"`
	PickupName  string `json:"pickup_name"`
	DropoffName string `json:"dropoff_name"`
	VehicleType string `json:"vehicle_type"`
	PlateNumber string `json:"plate_number"`
	CancelledBy *int   `json:"cancelled_by"`

	CancellationReason string `json:"cancellation_reason"`
}

type rideEnvelope struct {
	Ride           *ridePayload    `json:"ride"`
	Offer          json.RawMessage `json:"offer"`
	PreviousStatus string          `json:"previous_status"`
}

func (notifications *RealtimeNotifications) offerUpdate(envelope event.Envelope) {
	passengerID, err := strconv.Atoi(envelope.Scope.PassengerID)
	if err != nil || passengerID <= 0 {
		return
	}
	var payload offerUpdateEnvelope
	if json.Unmarshal(envelope.Payload, &payload) != nil {
		return
	}
	switch {
	case payload.Offer != nil && payload.Offer.Status == "pending" && payload.Reason == "":
		offer := payload.Offer
		notifications.notifier.Notify(domain.Message{
			Title:   "Driver offered " + formatPeso(offer.ProposedFee),
			Body:    "Tap to accept or decline.",
			Channel: domain.ChannelRides,
			Tag:     "ride-offer-" + strconv.Itoa(offer.SessionID),
			TTL:     _offerTTL,
			Data: map[string]string{
				"type":       "ride_offer",
				"session_id": strconv.Itoa(offer.SessionID),
			},
		}, passengerID)
	case payload.Session != nil && payload.Session.Status == "declined":
		notifications.tellPassenger(domain.Message{
			Title:   "Driver unavailable",
			Body:    "Try booking another driver.",
			Channel: domain.ChannelRides,
			Tag:     "ride-offer-" + strconv.Itoa(payload.Session.ID),
			TTL:     _rideUpdateTTL,
			Data: map[string]string{
				"type":       "no_driver",
				"session_id": strconv.Itoa(payload.Session.ID),
			},
		}, passengerID)
	}
}

func (notifications *RealtimeNotifications) DriverNearby(passengerID int) {
	if notifications.canTell(passengerID) {
		notifications.notifier.Notify(
			driverSearchMessage("Driver found", "Tap to book your ride.", "driver_found", _offerTTL),
			passengerID,
		)
	}
}

func (notifications *RealtimeNotifications) NoDriversNearby(passengerID int) {
	if notifications.canTell(passengerID) {
		notifications.tellPassenger(
			driverSearchMessage("No drivers nearby", "Try again in a moment.", "no_driver", _rideUpdateTTL),
			passengerID,
		)
	}
}

func (notifications *RealtimeNotifications) canTell(passengerID int) bool {
	return notifications != nil && notifications.notifier != nil && passengerID > 0
}

func driverSearchMessage(title, body, messageType string, ttl time.Duration) domain.Message {
	return domain.Message{
		Title:   title,
		Body:    body,
		Channel: domain.ChannelRides,
		Tag:     "driver-search",
		TTL:     ttl,
		Data:    map[string]string{"type": messageType},
	}
}

func (notifications *RealtimeNotifications) rideMatched(envelope event.Envelope) {
	payload, ok := decodeRide(envelope)
	if !ok {
		return
	}
	ride := payload.Ride
	vehicle := joinSummary(ride.VehicleType, ride.PlateNumber)
	if vehicle == "" {
		vehicle = "Tap to follow your trip."
	}
	notifications.tellPassenger(rideMessage(ride, "Your driver is on the way", vehicle, _rideUpdateTTL), ride.PassengerID)
	if len(payload.Offer) == 0 || ride.DriverID == nil {
		return
	}
	body := "Go to the pickup."
	if pickup := strings.TrimSpace(ride.PickupName); pickup != "" {
		body = "Pick up at " + pickup
	}
	notifications.notifier.Notify(rideMessage(ride, "Passenger confirmed", body, _rideUpdateTTL), *ride.DriverID)
}

func (notifications *RealtimeNotifications) rideStatus(envelope event.Envelope) {
	payload, ok := decodeRide(envelope)
	if !ok || payload.PreviousStatus == "" || payload.PreviousStatus == payload.Ride.Status {
		return
	}
	ride := payload.Ride
	switch ride.Status {
	case "arrived":
		notifications.tellPassenger(rideMessage(ride, "Driver arrived", "Your driver is waiting at the pickup.", _rideUpdateTTL), ride.PassengerID)
	case "completed":
		body := "Thanks for riding."
		if ride.FareAmount > 0 {
			body = "Fare " + formatPeso(ride.FareAmount) + ". Thanks for riding."
		}
		notifications.tellPassenger(rideMessage(ride, "Trip completed", body, _rideResultTTL), ride.PassengerID)
	case "cancelled":
		notifications.rideCancelled(ride)
	}
}

func (notifications *RealtimeNotifications) rideCancelled(ride *ridePayload) {
	driverID := 0
	if ride.DriverID != nil {
		driverID = *ride.DriverID
	}
	cancelledBy := 0
	if ride.CancelledBy != nil {
		cancelledBy = *ride.CancelledBy
	}
	if cancelledBy != ride.PassengerID {
		body := "Your trip was cancelled."
		if cancelledBy == driverID && driverID > 0 {
			body = "Your driver cancelled. Book another ride."
			if ride.CancellationReason == _passengerNoShow {
				body = "You were not at the pickup."
			}
		}
		notifications.tellPassenger(rideMessage(ride, "Trip cancelled", body, _rideResultTTL), ride.PassengerID)
	}
	if driverID > 0 && cancelledBy != driverID {
		body := "This trip was cancelled."
		if cancelledBy == ride.PassengerID {
			body = "The passenger cancelled."
		}
		notifications.notifier.Notify(rideMessage(ride, "Trip cancelled", body, _rideResultTTL), driverID)
	}
}

func decodeRide(envelope event.Envelope) (rideEnvelope, bool) {
	var payload rideEnvelope
	if json.Unmarshal(envelope.Payload, &payload) != nil || payload.Ride == nil || payload.Ride.ID <= 0 {
		return rideEnvelope{}, false
	}
	return payload, true
}

func rideMessage(ride *ridePayload, title, body string, ttl time.Duration) domain.Message {
	return domain.Message{
		Title:   title,
		Body:    body,
		Channel: domain.ChannelRides,
		Tag:     "ride-" + strconv.Itoa(ride.ID),
		TTL:     ttl,
		Data: map[string]string{
			"type":    "ride_update",
			"ride_id": strconv.Itoa(ride.ID),
			"status":  ride.Status,
		},
	}
}
