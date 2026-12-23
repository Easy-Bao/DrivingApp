package http

import (
	"errors"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type coordinateResponse struct {
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
}

type placeResponse struct {
	Name  string              `json:"name"`
	Point *coordinateResponse `json:"point"`
}

type partyResponse struct {
	ID    int    `json:"id"`
	Name  string `json:"name"`
	Phone string `json:"phone"`
}

type cancellationReviewResponse struct {
	Responsibility string `json:"responsibility"`
	Note           string `json:"note"`
	ReviewerName   string `json:"reviewer_name"`
	ReviewedAt     string `json:"reviewed_at"`
}

type cancellationResponse struct {
	Reason         string                      `json:"reason"`
	Responsibility string                      `json:"responsibility"`
	Details        string                      `json:"details"`
	CancelledBy    string                      `json:"cancelled_by"`
	Review         *cancellationReviewResponse `json:"review"`
}

type tripResponse struct {
	ID              int                   `json:"id"`
	Reference       string                `json:"reference"`
	Status          string                `json:"status"`
	FareAmount      int64                 `json:"fare_amount"`
	RideType        string                `json:"ride_type"`
	PaymentMethod   string                `json:"payment_method"`
	Pickup          placeResponse         `json:"pickup"`
	Dropoff         placeResponse         `json:"dropoff"`
	DistanceKm      *float64              `json:"distance_km"`
	DurationMinutes *float64              `json:"duration_minutes"`
	RequestedAt     string                `json:"requested_at"`
	CompletedAt     *time.Time            `json:"completed_at"`
	Passenger       partyResponse         `json:"passenger"`
	Driver          *partyResponse        `json:"driver"`
	VehicleType     string                `json:"vehicle_type"`
	PlateNumber     string                `json:"plate_number"`
	Cancellation    *cancellationResponse `json:"cancellation"`
}

type tripEventResponse struct {
	ID             int64  `json:"id"`
	Type           string `json:"type"`
	FromStatus     string `json:"from_status"`
	ToStatus       string `json:"to_status"`
	Reason         string `json:"reason"`
	Responsibility string `json:"responsibility"`
	Details        string `json:"details"`
	At             string `json:"at"`
	ActorName      string `json:"actor_name"`
	ActorRole      string `json:"actor_role"`
}

type tripDetailResponse struct {
	tripResponse
	Events []tripEventResponse `json:"events"`
}

type bidOfferResponse struct {
	ID          int    `json:"id"`
	DriverID    int    `json:"driver_id"`
	DriverName  string `json:"driver_name"`
	PlateNumber string `json:"plate_number"`
	VehicleType string `json:"vehicle_type"`
	FareAmount  int64  `json:"fare_amount"`
	Status      string `json:"status"`
	CreatedAt   string `json:"created_at"`
}

type bidSessionResponse struct {
	ID               int                `json:"id"`
	Reference        string             `json:"reference"`
	Status           string             `json:"status"`
	RideType         string             `json:"ride_type"`
	Pickup           string             `json:"pickup"`
	Dropoff          string             `json:"dropoff"`
	Note             string             `json:"note"`
	DistanceKm       float64            `json:"distance_km"`
	DurationMinutes  float64            `json:"duration_minutes"`
	OfferedFare      int64              `json:"offered_fare"`
	FareDiscount     string             `json:"fare_discount"`
	ExpiresAt        string             `json:"expires_at"`
	CreatedAt        string             `json:"created_at"`
	Passenger        partyResponse      `json:"passenger"`
	TargetDriver     *partyResponse     `json:"target_driver"`
	AcceptedDriverID int                `json:"accepted_driver_id"`
	Offers           []bidOfferResponse `json:"offers"`
}

func newPlace(place domain.TripPlace) placeResponse {
	response := placeResponse{Name: place.Name}
	if place.Point != nil {
		response.Point = &coordinateResponse{Latitude: place.Point.Latitude, Longitude: place.Point.Longitude}
	}
	return response
}

func newParty(party *domain.TripParty) *partyResponse {
	if party == nil {
		return nil
	}
	return &partyResponse{ID: party.ID, Name: party.Name, Phone: party.Phone}
}

func newTrip(trip domain.Trip) tripResponse {
	item := tripResponse{
		ID:              trip.ID,
		Reference:       trip.Reference,
		Status:          trip.Status,
		FareAmount:      trip.Fare,
		RideType:        trip.RideType,
		PaymentMethod:   trip.PaymentMethod,
		Pickup:          newPlace(trip.Pickup),
		Dropoff:         newPlace(trip.Dropoff),
		DistanceKm:      trip.DistanceKm,
		DurationMinutes: trip.DurationMinutes,
		RequestedAt:     trip.RequestedAt.UTC().Format(time.RFC3339),
		CompletedAt:     trip.CompletedAt,
		Passenger:       *newParty(&trip.Passenger),
		Driver:          newParty(trip.Driver),
		VehicleType:     trip.VehicleType,
		PlateNumber:     trip.PlateNumber,
	}
	if trip.Cancellation != nil {
		item.Cancellation = &cancellationResponse{
			Reason:         trip.Cancellation.Reason,
			Responsibility: trip.Cancellation.Responsibility,
			Details:        trip.Cancellation.Details,
			CancelledBy:    trip.Cancellation.CancelledBy,
		}
		if review := trip.Cancellation.Review; review != nil {
			item.Cancellation.Review = &cancellationReviewResponse{
				Responsibility: review.Responsibility,
				Note:           review.Note,
				ReviewerName:   review.ReviewerName,
				ReviewedAt:     review.ReviewedAt.UTC().Format(time.RFC3339),
			}
		}
	}
	return item
}

func (handler *Handler) tripsReady(w http.ResponseWriter) bool {
	if handler == nil || handler.trips == nil {
		response.Error(w, http.StatusInternalServerError, "Trips are temporarily unavailable.")
		return false
	}
	return true
}

func (handler *Handler) Trips(w http.ResponseWriter, r *http.Request) {
	if !handler.tripsReady(w) {
		return
	}
	view, err := domain.ParseTripView(r.URL.Query().Get("view"))
	if err != nil {
		response.Error(w, http.StatusBadRequest, "view must be all, active, cancelled or pending_review")
		return
	}
	query, ok := listQueryFromRequest(w, r)
	if !ok {
		return
	}
	page, err := handler.trips.Trips(r.Context(), view, query)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Trips are temporarily unavailable.")
		return
	}
	body := listPageBody(page, newTrip)
	body["view"] = view
	response.JSON(w, http.StatusOK, body)
}

func (handler *Handler) Trip(w http.ResponseWriter, r *http.Request) {
	if !handler.tripsReady(w) {
		return
	}
	rideID, ok := sharedrequest.PositiveIntParam(w, r, "id", "invalid trip id")
	if !ok {
		return
	}
	detail, err := handler.trips.Trip(r.Context(), rideID)
	if errors.Is(err, domain.ErrTripNotFound) {
		response.Error(w, http.StatusNotFound, "This trip was not found.")
		return
	}
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Trips are temporarily unavailable.")
		return
	}
	events := make([]tripEventResponse, 0, len(detail.Events))
	for _, event := range detail.Events {
		events = append(events, tripEventResponse{
			ID:             event.ID,
			Type:           event.Type,
			FromStatus:     event.FromStatus,
			ToStatus:       event.ToStatus,
			Reason:         event.Reason,
			Responsibility: event.Responsibility,
			Details:        event.Details,
			At:             event.At.UTC().Format(time.RFC3339),
			ActorName:      event.ActorName,
			ActorRole:      event.ActorRole,
		})
	}
	response.JSON(w, http.StatusOK, tripDetailResponse{tripResponse: newTrip(detail.Trip), Events: events})
}

func (handler *Handler) BidSessions(w http.ResponseWriter, r *http.Request) {
	if !handler.tripsReady(w) {
		return
	}
	view, err := domain.ParseBidSessionView(r.URL.Query().Get("view"))
	if err != nil {
		response.Error(w, http.StatusBadRequest, "view must be all or open")
		return
	}
	query, ok := listQueryFromRequest(w, r)
	if !ok {
		return
	}
	page, err := handler.trips.BidSessions(r.Context(), view, query)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Bidding is temporarily unavailable.")
		return
	}
	body := listPageBody(page, newBidSessionResponse)
	body["view"] = view
	response.JSON(w, http.StatusOK, body)
}

func newBidSessionResponse(session domain.BidSession) bidSessionResponse {
	offers := make([]bidOfferResponse, 0, len(session.Offers))
	for _, offer := range session.Offers {
		offers = append(offers, bidOfferResponse{
			ID:          offer.ID,
			DriverID:    offer.DriverID,
			DriverName:  offer.DriverName,
			PlateNumber: offer.PlateNumber,
			VehicleType: offer.VehicleType,
			FareAmount:  offer.Fare,
			Status:      offer.Status,
			CreatedAt:   offer.CreatedAt.UTC().Format(time.RFC3339),
		})
	}
	return bidSessionResponse{
		ID:               session.ID,
		Reference:        session.Reference,
		Status:           session.Status,
		RideType:         session.RideType,
		Pickup:           session.Pickup,
		Dropoff:          session.Dropoff,
		Note:             session.Note,
		DistanceKm:       session.DistanceKm,
		DurationMinutes:  session.DurationMinutes,
		OfferedFare:      session.OfferedFare,
		FareDiscount:     session.FareDiscount,
		ExpiresAt:        session.ExpiresAt.UTC().Format(time.RFC3339),
		CreatedAt:        session.CreatedAt.UTC().Format(time.RFC3339),
		Passenger:        *newParty(&session.Passenger),
		TargetDriver:     newParty(session.TargetDriver),
		AcceptedDriverID: session.AcceptedDriverID,
		Offers:           offers,
	}
}
