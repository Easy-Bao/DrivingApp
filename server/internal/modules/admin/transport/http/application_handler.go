package http

import (
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/go-chi/chi/v5"
)

type applicationDocumentResponse struct {
	ID          int       `json:"id"`
	Type        string    `json:"document_type"`
	Status      string    `json:"status"`
	ContentType string    `json:"content_type"`
	SubmittedAt time.Time `json:"submitted_at"`
	Reason      string    `json:"rejection_reason"`
	ExpiresOn   *string   `json:"expires_on"`
}

type driverApplicationResponse struct {
	DriverID      int                           `json:"driver_id"`
	Name          string                        `json:"name"`
	Email         string                        `json:"email"`
	Phone         string                        `json:"phone"`
	VehicleType   string                        `json:"vehicle_type"`
	PlateNumber   string                        `json:"plate_number"`
	Status        string                        `json:"status"`
	AccountStatus string                        `json:"account_status"`
	AppliedAt     time.Time                     `json:"applied_at"`
	Documents     []applicationDocumentResponse `json:"documents"`
}

func newDriverApplicationResponse(application domain.DriverApplication) driverApplicationResponse {
	body := driverApplicationResponse{
		DriverID:      application.DriverID,
		Name:          application.Name,
		Email:         application.Email,
		Phone:         application.Phone,
		VehicleType:   application.VehicleType,
		PlateNumber:   application.PlateNumber,
		Status:        string(application.Status()),
		AccountStatus: application.AccountStatus,
		AppliedAt:     application.AppliedAt.UTC(),
		Documents:     make([]applicationDocumentResponse, 0, len(application.Documents)),
	}
	for _, document := range application.Documents {
		item := applicationDocumentResponse{
			ID:          document.ID,
			Type:        document.Type,
			Status:      document.Status,
			ContentType: document.ContentType,
			SubmittedAt: document.SubmittedAt.UTC(),
			Reason:      document.Reason,
		}
		if document.ExpiresOn != nil {
			date := document.ExpiresOn.Format(time.DateOnly)
			item.ExpiresOn = &date
		}
		body.Documents = append(body.Documents, item)
	}
	return body
}

func (handler *Handler) DriverApplications(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.applications == nil {
		response.Error(w, http.StatusInternalServerError, "Driver applications are temporarily unavailable.")
		return
	}
	applications, hasMore, err := handler.applications.List(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Driver applications are temporarily unavailable.")
		return
	}
	items := make([]driverApplicationResponse, 0, len(applications))
	for _, application := range applications {
		items = append(items, newDriverApplicationResponse(application))
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) DriverApplication(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.applications == nil {
		response.Error(w, http.StatusInternalServerError, "Driver applications are temporarily unavailable.")
		return
	}
	driverID, err := strconv.Atoi(chi.URLParam(r, "id"))
	if err != nil || driverID <= 0 {
		response.Error(w, http.StatusBadRequest, "invalid driver id")
		return
	}
	application, err := handler.applications.Get(r.Context(), driverID)
	if errors.Is(err, domain.ErrApplicationNotFound) {
		response.Error(w, http.StatusNotFound, "This driver application was not found.")
		return
	}
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Driver applications are temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, newDriverApplicationResponse(application))
}
