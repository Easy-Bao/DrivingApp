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

const maxSafetyPayloadBytes = 8 << 10

type cancellationReviewRequest struct {
	Responsibility string `json:"responsibility"`
	Note           string `json:"note"`
}

type safetyReviewRequest struct {
	Status string `json:"status"`
	Note   string `json:"note"`
}

type emergencyResolutionRequest struct {
	Summary string `json:"summary"`
}

type safetyReportResponse struct {
	ID           int           `json:"id"`
	RideID       int           `json:"ride_id"`
	Reference    string        `json:"reference"`
	ReporterRole string        `json:"reporter_role"`
	Category     string        `json:"category"`
	Severity     string        `json:"severity"`
	Description  string        `json:"description"`
	Status       string        `json:"status"`
	SubmittedAt  string        `json:"submitted_at"`
	Reporter     partyResponse `json:"reporter"`
	Reported     partyResponse `json:"reported"`
	Pickup       string        `json:"pickup"`
	Dropoff      string        `json:"dropoff"`
	ReviewNote   string        `json:"review_note"`
	ReviewedAt   *time.Time    `json:"reviewed_at"`
	ReviewerName string        `json:"reviewer_name"`
}

type emergencyStopResponse struct {
	ID                int64         `json:"id"`
	RideID            int           `json:"ride_id"`
	Reference         string        `json:"reference"`
	Reason            string        `json:"reason"`
	Details           string        `json:"details"`
	FromStatus        string        `json:"from_status"`
	Critical          bool          `json:"critical"`
	TriggeredAt       string        `json:"triggered_at"`
	TriggeredByName   string        `json:"triggered_by_name"`
	TriggeredByRole   string        `json:"triggered_by_role"`
	Passenger         partyResponse `json:"passenger"`
	Driver            partyResponse `json:"driver"`
	PlateNumber       string        `json:"plate_number"`
	VehicleType       string        `json:"vehicle_type"`
	Pickup            placeResponse `json:"pickup"`
	Dropoff           placeResponse `json:"dropoff"`
	ResolutionSummary string        `json:"resolution_summary"`
	ResolvedAt        *time.Time    `json:"resolved_at"`
	ResolverName      string        `json:"resolver_name"`
}

func (handler *Handler) safetyReady(w http.ResponseWriter) bool {
	if handler == nil || handler.safety == nil {
		response.Error(w, http.StatusInternalServerError, "Safety tools are temporarily unavailable.")
		return false
	}
	return true
}

func writeSafetyError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrTripNotFound):
		response.Error(w, http.StatusNotFound, "This trip was not found.")
	case errors.Is(err, domain.ErrTripNotCancelled):
		response.Error(w, http.StatusConflict, "Only cancelled trips can be reviewed.")
	case errors.Is(err, domain.ErrSafetyReportNotFound):
		response.Error(w, http.StatusNotFound, "This safety report was not found.")
	case errors.Is(err, domain.ErrEmergencyNotFound):
		response.Error(w, http.StatusNotFound, "This emergency stop was not found.")
	case errors.Is(err, domain.ErrEmergencyAlreadyResolved):
		response.Error(w, http.StatusConflict, "This emergency stop is already resolved.")
	case errors.Is(err, domain.ErrInvalidResponsibility):
		response.Error(w, http.StatusUnprocessableEntity, "Choose who is responsible for the cancellation.")
	case errors.Is(err, domain.ErrInvalidReportStatus):
		response.Error(w, http.StatusUnprocessableEntity, "Choose under review, resolved or dismissed.")
	case errors.Is(err, domain.ErrReviewNoteRequired):
		response.Error(w, http.StatusUnprocessableEntity, "Add a note explaining the decision.")
	case errors.Is(err, domain.ErrReviewNoteTooLong):
		response.Error(w, http.StatusUnprocessableEntity, "The note is too long.")
	default:
		response.Error(w, http.StatusInternalServerError, "Safety tools are temporarily unavailable.")
	}
}

func (handler *Handler) adminPrincipal(w http.ResponseWriter, r *http.Request) (int, bool) {
	principal, ok := middleware.PrincipalFromRequest(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return 0, false
	}
	return principal.UserID, true
}

func (handler *Handler) ReviewCancellation(w http.ResponseWriter, r *http.Request) {
	if !handler.safetyReady(w) {
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	rideID, ok := userIDParam(r)
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid trip id")
		return
	}
	var payload cancellationReviewRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSafetyPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid review payload")
		return
	}
	if err := handler.safety.ReviewCancellation(r.Context(), rideID, adminID, payload.Responsibility, payload.Note); err != nil {
		writeSafetyError(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) SafetyReports(w http.ResponseWriter, r *http.Request) {
	if !handler.safetyReady(w) {
		return
	}
	reports, hasMore, err := handler.safety.SafetyReports(r.Context())
	if err != nil {
		writeSafetyError(w, err)
		return
	}
	items := make([]safetyReportResponse, 0, len(reports))
	for _, report := range reports {
		items = append(items, safetyReportResponse{
			ID:           report.ID,
			RideID:       report.RideID,
			Reference:    report.Reference,
			ReporterRole: report.ReporterRole,
			Category:     report.Category,
			Severity:     report.Severity,
			Description:  report.Description,
			Status:       report.Status,
			SubmittedAt:  report.SubmittedAt.UTC().Format(time.RFC3339),
			Reporter:     *newParty(&report.Reporter),
			Reported:     *newParty(&report.Reported),
			Pickup:       report.Pickup,
			Dropoff:      report.Dropoff,
			ReviewNote:   report.ReviewNote,
			ReviewedAt:   report.ReviewedAt,
			ReviewerName: report.ReviewerName,
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) ReviewSafetyReport(w http.ResponseWriter, r *http.Request) {
	if !handler.safetyReady(w) {
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	reportID, ok := userIDParam(r)
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid report id")
		return
	}
	var payload safetyReviewRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSafetyPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid review payload")
		return
	}
	if err := handler.safety.ReviewSafetyReport(r.Context(), reportID, adminID, payload.Status, payload.Note); err != nil {
		writeSafetyError(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) EmergencyStops(w http.ResponseWriter, r *http.Request) {
	if !handler.safetyReady(w) {
		return
	}
	stops, hasMore, err := handler.safety.EmergencyStops(r.Context())
	if err != nil {
		writeSafetyError(w, err)
		return
	}
	items := make([]emergencyStopResponse, 0, len(stops))
	for _, stop := range stops {
		items = append(items, emergencyStopResponse{
			ID:                stop.ID,
			RideID:            stop.RideID,
			Reference:         stop.Reference,
			Reason:            stop.Reason,
			Details:           stop.Details,
			FromStatus:        stop.FromStatus,
			Critical:          stop.Critical(),
			TriggeredAt:       stop.TriggeredAt.UTC().Format(time.RFC3339),
			TriggeredByName:   stop.TriggeredByName,
			TriggeredByRole:   stop.TriggeredByRole,
			Passenger:         *newParty(&stop.Passenger),
			Driver:            *newParty(&stop.Driver),
			PlateNumber:       stop.PlateNumber,
			VehicleType:       stop.VehicleType,
			Pickup:            newPlace(stop.Pickup),
			Dropoff:           newPlace(stop.Dropoff),
			ResolutionSummary: stop.ResolutionSummary,
			ResolvedAt:        stop.ResolvedAt,
			ResolverName:      stop.ResolverName,
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) ResolveEmergencyStop(w http.ResponseWriter, r *http.Request) {
	if !handler.safetyReady(w) {
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	eventID, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil || eventID <= 0 {
		response.Error(w, http.StatusBadRequest, "invalid emergency id")
		return
	}
	var payload emergencyResolutionRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSafetyPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid resolution payload")
		return
	}
	if err := handler.safety.ResolveEmergencyStop(r.Context(), eventID, adminID, payload.Summary); err != nil {
		writeSafetyError(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
