package http

import (
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const lostItemsUnavailable = "Lost item reports are temporarily unavailable."

type lostItemReportResponse struct {
	ID          int                   `json:"id"`
	RideID      int                   `json:"ride_id"`
	Reference   string                `json:"reference"`
	Description string                `json:"description"`
	Status      domain.LostItemStatus `json:"status"`
	DriverNote  string                `json:"driver_note"`
	ReportedAt  time.Time             `json:"reported_at"`
	RespondedAt *time.Time            `json:"responded_at"`
	Rider       partyResponse         `json:"rider"`
	Driver      partyResponse         `json:"driver"`
	Pickup      string                `json:"pickup"`
	Dropoff     string                `json:"dropoff"`
}

func newLostItemReportResponse(report domain.LostItemReport) lostItemReportResponse {
	return lostItemReportResponse{
		ID:          report.ID,
		RideID:      report.RideID,
		Reference:   report.Reference,
		Description: report.Description,
		Status:      report.Status,
		DriverNote:  report.DriverNote,
		ReportedAt:  report.ReportedAt.UTC(),
		RespondedAt: optionalUTC(report.RespondedAt),
		Rider:       *newParty(&report.Rider),
		Driver:      *newParty(&report.Driver),
		Pickup:      report.Pickup,
		Dropoff:     report.Dropoff,
	}
}

func optionalUTC(at *time.Time) *time.Time {
	if at == nil {
		return nil
	}
	utc := at.UTC()
	return &utc
}

func (handler *Handler) LostItemReports(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.lostItems == nil {
		response.Error(w, http.StatusInternalServerError, lostItemsUnavailable)
		return
	}
	query, ok := listQueryFromRequest(w, r)
	if !ok {
		return
	}
	page, err := handler.lostItems.LostItemReports(r.Context(), query)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, lostItemsUnavailable)
		return
	}
	writeListPage(w, page, newLostItemReportResponse)
}
