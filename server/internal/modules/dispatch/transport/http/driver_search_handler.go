package http

import (
	"errors"
	"net/http"

	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const _driverSearchUnavailable = "Driver search is temporarily unavailable."

type DriverSearchRequest struct {
	PickupLatitude  *float64 `json:"pickup_latitude"`
	PickupLongitude *float64 `json:"pickup_longitude"`
}

func (handler *Handler) ContinueDriverSearch(w http.ResponseWriter, r *http.Request) {
	passengerID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	var input DriverSearchRequest
	if sharedrequest.DecodeJSONV2(w, r, &input, 1<<10) != nil ||
		input.PickupLatitude == nil || input.PickupLongitude == nil {
		response.Error(w, http.StatusBadRequest, "invalid driver search")
		return
	}
	err := handler.driverSearches.Continue(r.Context(), passengerID, *input.PickupLatitude, *input.PickupLongitude)
	writeDriverSearchResult(w, err)
}

func (handler *Handler) StopDriverSearch(w http.ResponseWriter, r *http.Request) {
	passengerID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	writeDriverSearchResult(w, handler.driverSearches.Stop(r.Context(), passengerID))
}

func writeDriverSearchResult(w http.ResponseWriter, err error) {
	switch {
	case err == nil:
		w.WriteHeader(http.StatusNoContent)
	case errors.Is(err, dispatchdomain.ErrInvalidDriverSearch):
		response.Error(w, http.StatusBadRequest, "invalid driver search")
	default:
		response.Error(w, http.StatusServiceUnavailable, _driverSearchUnavailable)
	}
}
