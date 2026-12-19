package http

import (
	"net/http"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type LostItemReportRequest struct {
	Description string `json:"description"`
}

type LostItemAnswerRequest struct {
	Found *bool  `json:"found"`
	Note  string `json:"note"`
}

type LostItemReportResponse struct {
	ID          int                   `json:"id"`
	RideID      int                   `json:"ride_id"`
	Description string                `json:"description"`
	Status      domain.LostItemStatus `json:"status"`
	DriverNote  string                `json:"driver_note"`
	PickupName  string                `json:"pickup_name,omitempty"`
	DropoffName string                `json:"dropoff_name,omitempty"`
	CompletedAt string                `json:"completed_at,omitempty"`
	CreatedAt   string                `json:"created_at"`
	RespondedAt string                `json:"responded_at,omitempty"`
}

func NewLostItemReportResponse(report domain.LostItemReport) LostItemReportResponse {
	return LostItemReportResponse{
		ID:          report.ID,
		RideID:      report.RideID,
		Description: report.Description,
		Status:      report.Status,
		DriverNote:  report.DriverNote,
		PickupName:  report.PickupName,
		DropoffName: report.DropoffName,
		CompletedAt: report.CompletedAt,
		CreatedAt:   report.CreatedAt,
		RespondedAt: report.RespondedAt,
	}
}

func (handler *Handler) ReportLostItem(w http.ResponseWriter, r *http.Request) {
	passengerID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	rideID, ok := sharedrequest.PositiveIntParam(w, r, "id", "invalid ride id")
	if !ok {
		return
	}
	var input LostItemReportRequest
	if sharedrequest.DecodeJSONV2(w, r, &input, 8<<10) != nil {
		response.Error(w, http.StatusBadRequest, safeRideError(domain.ErrLostItemInvalid))
		return
	}
	report, err := handler.service.ReportLostItem(r.Context(), rideID, passengerID, input.Description)
	if err != nil {
		response.Error(w, rideErrorStatus(err), safeRideError(err))
		return
	}
	response.JSON(w, http.StatusCreated, NewLostItemReportResponse(report))
}

func (handler *Handler) LostItemReport(w http.ResponseWriter, r *http.Request) {
	userID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	rideID, ok := sharedrequest.PositiveIntParam(w, r, "id", "invalid ride id")
	if !ok {
		return
	}
	report, err := handler.service.LostItemReport(r.Context(), rideID, userID)
	if err != nil {
		response.Error(w, rideErrorStatus(err), safeRideError(err))
		return
	}
	response.JSON(w, http.StatusOK, NewLostItemReportResponse(report))
}

func (handler *Handler) PendingLostItemReports(w http.ResponseWriter, r *http.Request) {
	driverID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	reports, err := handler.service.PendingLostItemReports(r.Context(), driverID)
	if err != nil {
		response.Error(w, rideErrorStatus(err), safeRideError(err))
		return
	}
	items := make([]LostItemReportResponse, 0, len(reports))
	for _, report := range reports {
		items = append(items, NewLostItemReportResponse(report))
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items})
}

func (handler *Handler) AnswerLostItem(w http.ResponseWriter, r *http.Request) {
	driverID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	reportID, ok := sharedrequest.PositiveIntParam(w, r, "id", "invalid lost item report id")
	if !ok {
		return
	}
	var input LostItemAnswerRequest
	if sharedrequest.DecodeJSONV2(w, r, &input, 8<<10) != nil || input.Found == nil {
		response.Error(w, http.StatusBadRequest, safeRideError(domain.ErrLostItemInvalid))
		return
	}
	report, err := handler.service.RespondLostItem(r.Context(), domain.LostItemResponse{
		ReportID: reportID,
		DriverID: driverID,
		Found:    *input.Found,
		Note:     input.Note,
	})
	if err != nil {
		response.Error(w, rideErrorStatus(err), safeRideError(err))
		return
	}
	response.JSON(w, http.StatusOK, NewLostItemReportResponse(report))
}
