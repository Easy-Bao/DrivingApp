package http

import (
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type driverDocumentResponse struct {
	ID           int        `json:"id"`
	DriverID     int        `json:"driver_id"`
	DriverName   string     `json:"driver_name"`
	DriverEmail  string     `json:"driver_email"`
	DriverPhone  string     `json:"driver_phone"`
	VehicleType  string     `json:"vehicle_type"`
	PlateNumber  string     `json:"plate_number"`
	Type         string     `json:"document_type"`
	Status       string     `json:"status"`
	ContentType  string     `json:"content_type"`
	SizeBytes    int64      `json:"size_bytes"`
	SubmittedAt  time.Time  `json:"submitted_at"`
	ReviewedAt   *time.Time `json:"reviewed_at"`
	ReviewerName string     `json:"reviewer_name"`
	Reason       string     `json:"rejection_reason"`
	ExpiresOn    *string    `json:"expires_on"`
	RemindedAt   *time.Time `json:"expiry_reminder_sent_at"`
	Replaced     bool       `json:"replaced"`
}

type driverDocumentsResponse struct {
	View    string                   `json:"view"`
	Items   []driverDocumentResponse `json:"items"`
	HasMore bool                     `json:"has_more"`
}

func (handler *Handler) DriverDocuments(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.documents == nil {
		response.Error(w, http.StatusInternalServerError, "Documents are temporarily unavailable.")
		return
	}
	view, err := domain.ParseDocumentView(r.URL.Query().Get("view"))
	if err != nil {
		response.Error(w, http.StatusBadRequest, "Choose pending, rejected or expiring.")
		return
	}
	documents, hasMore, err := handler.documents.List(r.Context(), view)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Documents are temporarily unavailable.")
		return
	}
	body := driverDocumentsResponse{
		View:    string(view),
		Items:   make([]driverDocumentResponse, 0, len(documents)),
		HasMore: hasMore,
	}
	for _, document := range documents {
		item := driverDocumentResponse{
			ID:           document.ID,
			DriverID:     document.DriverID,
			DriverName:   document.DriverName,
			DriverEmail:  document.DriverEmail,
			DriverPhone:  document.DriverPhone,
			VehicleType:  document.VehicleType,
			PlateNumber:  document.PlateNumber,
			Type:         document.Type,
			Status:       document.Status,
			ContentType:  document.ContentType,
			SizeBytes:    document.SizeBytes,
			SubmittedAt:  document.SubmittedAt.UTC(),
			ReviewedAt:   document.ReviewedAt,
			ReviewerName: document.ReviewerName,
			Reason:       document.Reason,
			RemindedAt:   document.RemindedAt,
			Replaced:     document.Replaced,
		}
		if document.ExpiresOn != nil {
			date := document.ExpiresOn.Format(time.DateOnly)
			item.ExpiresOn = &date
		}
		body.Items = append(body.Items, item)
	}
	response.JSON(w, http.StatusOK, body)
}
