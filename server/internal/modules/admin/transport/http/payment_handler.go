package http

import (
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type driverEarningsResponse struct {
	DriverID       int        `json:"driver_id"`
	Name           string     `json:"name"`
	Phone          string     `json:"phone"`
	PlateNumber    string     `json:"plate_number"`
	AccountStatus  string     `json:"account_status"`
	CompletedTrips int64      `json:"completed_trips"`
	FaresAmount    int64      `json:"fares_amount"`
	LastTripAt     *time.Time `json:"last_trip_at"`
}

func (handler *Handler) DriverEarnings(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.payments == nil {
		response.Error(w, http.StatusInternalServerError, "Payments are temporarily unavailable.")
		return
	}
	query, ok := listQueryFromRequest(w, r)
	if !ok {
		return
	}
	page, err := handler.payments.DriverEarnings(r.Context(), query)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Payments are temporarily unavailable.")
		return
	}
	writeListPage(w, page, func(row domain.DriverEarnings) driverEarningsResponse {
		return driverEarningsResponse{
			DriverID:       row.DriverID,
			Name:           row.Name,
			Phone:          row.Phone,
			PlateNumber:    row.PlateNumber,
			AccountStatus:  row.AccountStatus,
			CompletedTrips: row.CompletedTrips,
			FaresAmount:    row.FaresAmount,
			LastTripAt:     row.LastTripAt,
		}
	})
}
