package http

import (
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/go-chi/chi/v5"
)

const maxSuspensionPayloadBytes = 4 << 10

type standingResponse struct {
	Status           string     `json:"account_status"`
	SuspensionReason string     `json:"suspension_reason"`
	SuspendedAt      *time.Time `json:"suspended_at"`
}

type managedDriverResponse struct {
	ID             int     `json:"id"`
	Name           string  `json:"name"`
	Email          string  `json:"email"`
	Phone          string  `json:"phone"`
	Verified       bool    `json:"verified"`
	JoinedAt       string  `json:"joined_at"`
	VehicleType    string  `json:"vehicle_type"`
	PlateNumber    string  `json:"plate_number"`
	Rating         float64 `json:"rating"`
	RatingCount    int64   `json:"rating_count"`
	Online         bool    `json:"online"`
	WalletBalance  int64   `json:"wallet_balance"`
	CompletedTrips int64   `json:"completed_trips"`
	standingResponse
}

type managedRiderResponse struct {
	ID             int     `json:"id"`
	Name           string  `json:"name"`
	Email          string  `json:"email"`
	Phone          string  `json:"phone"`
	JoinedAt       string  `json:"joined_at"`
	CompletedTrips int64   `json:"completed_trips"`
	CancelledTrips int64   `json:"cancelled_trips"`
	SpendAmount    int64   `json:"spend_amount"`
	Rating         float64 `json:"rating"`
	RatingCount    int64   `json:"rating_count"`
	standingResponse
}

type suspendRequest struct {
	Reason string `json:"reason"`
}

func newStanding(standing domain.AccountStanding) standingResponse {
	return standingResponse{
		Status:           standing.Status,
		SuspensionReason: standing.SuspensionReason,
		SuspendedAt:      standing.SuspendedAt,
	}
}

func (handler *Handler) usersReady(w http.ResponseWriter) bool {
	if handler == nil || handler.users == nil {
		response.Error(w, http.StatusInternalServerError, "Accounts are temporarily unavailable.")
		return false
	}
	return true
}

func (handler *Handler) Drivers(w http.ResponseWriter, r *http.Request) {
	if !handler.usersReady(w) {
		return
	}
	drivers, hasMore, err := handler.users.Drivers(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Accounts are temporarily unavailable.")
		return
	}
	items := make([]managedDriverResponse, 0, len(drivers))
	for _, driver := range drivers {
		items = append(items, managedDriverResponse{
			ID:               driver.ID,
			Name:             driver.Name,
			Email:            driver.Email,
			Phone:            driver.Phone,
			Verified:         driver.Verified,
			JoinedAt:         driver.JoinedAt.UTC().Format(time.RFC3339),
			VehicleType:      driver.VehicleType,
			PlateNumber:      driver.PlateNumber,
			Rating:           driver.Rating,
			RatingCount:      driver.RatingCount,
			Online:           driver.Online,
			WalletBalance:    driver.WalletBalance,
			CompletedTrips:   driver.CompletedTrips,
			standingResponse: newStanding(driver.Standing),
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) Riders(w http.ResponseWriter, r *http.Request) {
	if !handler.usersReady(w) {
		return
	}
	riders, hasMore, err := handler.users.Riders(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Accounts are temporarily unavailable.")
		return
	}
	items := make([]managedRiderResponse, 0, len(riders))
	for _, rider := range riders {
		items = append(items, managedRiderResponse{
			ID:               rider.ID,
			Name:             rider.Name,
			Email:            rider.Email,
			Phone:            rider.Phone,
			JoinedAt:         rider.JoinedAt.UTC().Format(time.RFC3339),
			CompletedTrips:   rider.CompletedTrips,
			CancelledTrips:   rider.CancelledTrips,
			SpendAmount:      rider.SpendAmount,
			Rating:           rider.Rating,
			RatingCount:      rider.RatingCount,
			standingResponse: newStanding(rider.Standing),
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func writeUserError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrUserNotFound):
		response.Error(w, http.StatusNotFound, "This account was not found.")
	case errors.Is(err, domain.ErrUserAlreadySuspended):
		response.Error(w, http.StatusConflict, "This account is already suspended.")
	case errors.Is(err, domain.ErrCannotSuspendSelf):
		response.Error(w, http.StatusConflict, "You cannot suspend your own account.")
	case errors.Is(err, domain.ErrUserNotSuspended):
		response.Error(w, http.StatusConflict, "This account is not suspended.")
	case errors.Is(err, domain.ErrSuspensionReasonRequired):
		response.Error(w, http.StatusUnprocessableEntity, "Add a reason for the suspension.")
	case errors.Is(err, domain.ErrSuspensionReasonTooLong):
		response.Error(w, http.StatusUnprocessableEntity, "Keep the reason under 500 characters.")
	default:
		response.Error(w, http.StatusInternalServerError, "Accounts are temporarily unavailable.")
	}
}

func userIDParam(r *http.Request) (int, bool) {
	id, err := strconv.Atoi(chi.URLParam(r, "id"))
	return id, err == nil && id > 0
}

func (handler *Handler) suspend(role domain.ManagedRole) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if !handler.usersReady(w) {
			return
		}
		principal, ok := middleware.PrincipalFromRequest(r)
		if !ok {
			response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
			return
		}
		userID, ok := userIDParam(r)
		if !ok {
			response.Error(w, http.StatusBadRequest, "invalid account id")
			return
		}
		var payload suspendRequest
		if sharedrequest.DecodeJSONV2(w, r, &payload, maxSuspensionPayloadBytes) != nil {
			response.Error(w, http.StatusBadRequest, "invalid suspension payload")
			return
		}
		if err := handler.users.Suspend(r.Context(), role, userID, principal.UserID, payload.Reason); err != nil {
			writeUserError(w, err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}

func (handler *Handler) reactivate(role domain.ManagedRole) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if !handler.usersReady(w) {
			return
		}
		userID, ok := userIDParam(r)
		if !ok {
			response.Error(w, http.StatusBadRequest, "invalid account id")
			return
		}
		if err := handler.users.Reactivate(r.Context(), role, userID); err != nil {
			writeUserError(w, err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}
