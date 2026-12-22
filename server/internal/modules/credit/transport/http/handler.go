package http

import (
	"errors"
	"net/http"
	"strconv"
	"time"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type Handler struct {
	service *creditapp.Service
}

func NewHandler(service *creditapp.Service) *Handler {
	return &Handler{service: service}
}

type SummaryResponse struct {
	Balance         int64 `json:"balance"`
	BookingFee      int64 `json:"booking_fee"`
	CanTakeBookings bool  `json:"can_take_bookings"`
}

type EntryResponse struct {
	ID               int64     `json:"id"`
	Kind             string    `json:"kind"`
	Amount           int64     `json:"amount"`
	BalanceAfter     int64     `json:"balance_after"`
	RideID           *int      `json:"ride_id,omitempty"`
	BookingReference string    `json:"booking_reference,omitempty"`
	TopUpID          *int64    `json:"top_up_id,omitempty"`
	TopUpReference   string    `json:"top_up_reference,omitempty"`
	CreatedAt        time.Time `json:"created_at"`
}

type EntryPageResponse struct {
	Items      []EntryResponse  `json:"items"`
	NextBefore *int64           `json:"next_before"`
	Summary    *SummaryResponse `json:"summary,omitempty"`
}

func (handler *Handler) Summary(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	summary, err := handler.service.Summary(request.Context(), driverID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, newSummaryResponse(summary))
}

func newSummaryResponse(summary domain.Summary) SummaryResponse {
	return SummaryResponse{
		Balance:         summary.Balance,
		BookingFee:      summary.BookingFee,
		CanTakeBookings: summary.CanTakeBookings,
	}
}

func (handler *Handler) Entries(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	beforeID, limit, ok := parseEntryPageRequest(writer, request)
	if !ok {
		return
	}
	handler.writeEntryPage(writer, request, driverID, beforeID, limit)
}

func (handler *Handler) AdminDriverEntries(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid driver id")
	if !ok {
		return
	}
	beforeID, limit, ok := parseEntryPageRequest(writer, request)
	if !ok {
		return
	}
	if beforeID > 0 {
		handler.writeEntryPage(writer, request, driverID, beforeID, limit)
		return
	}
	summary, page, err := handler.service.History(request.Context(), driverID, limit)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	current := newSummaryResponse(summary)
	response.JSON(writer, http.StatusOK, newEntryPageResponse(page, &current))
}

func (handler *Handler) writeEntryPage(
	writer http.ResponseWriter,
	request *http.Request,
	driverID int,
	beforeID int64,
	limit int,
) {
	page, err := handler.service.Entries(request.Context(), driverID, beforeID, limit)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, newEntryPageResponse(page, nil))
}

func parseEntryPageRequest(writer http.ResponseWriter, request *http.Request) (int64, int, bool) {
	query := request.URL.Query()
	beforeID, okBefore := optionalPositiveInt64(query.Get("before"))
	limit, okLimit := optionalPositiveInt64(query.Get("limit"))
	if !okBefore || !okLimit {
		response.Error(writer, http.StatusBadRequest, "The page request is invalid.")
		return 0, 0, false
	}
	return beforeID, int(min(limit, creditapp.MaxEntryPageSize)), true
}

func newEntryPageResponse(page creditapp.EntryPage, summary *SummaryResponse) EntryPageResponse {
	items := make([]EntryResponse, 0, len(page.Entries))
	for _, entry := range page.Entries {
		items = append(items, NewEntryResponse(entry))
	}
	result := EntryPageResponse{Items: items, Summary: summary}
	if page.NextBeforeID > 0 {
		next := page.NextBeforeID
		result.NextBefore = &next
	}
	return result
}

func NewEntryResponse(entry domain.Entry) EntryResponse {
	return EntryResponse{
		ID:               entry.ID,
		Kind:             string(entry.Kind),
		Amount:           entry.Amount,
		BalanceAfter:     entry.BalanceAfter,
		RideID:           entry.RideID,
		BookingReference: entry.BookingReference,
		TopUpID:          entry.TopUpID,
		TopUpReference:   entry.TopUpReference,
		CreatedAt:        entry.CreatedAt.UTC(),
	}
}

func optionalPositiveInt64(raw string) (int64, bool) {
	if raw == "" {
		return 0, true
	}
	value, err := strconv.ParseInt(raw, 10, 64)
	if err != nil || value <= 0 {
		return 0, false
	}
	return value, true
}

func writeServiceError(writer http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, creditapp.ErrServiceUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "Credits are unavailable right now. Try again.")
	default:
		response.Error(writer, http.StatusInternalServerError, "Credits are unavailable right now. Try again.")
	}
}
