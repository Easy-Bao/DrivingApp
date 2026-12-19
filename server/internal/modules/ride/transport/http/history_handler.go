package http

import (
	"crypto/sha256"
	"encoding/hex"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

func parseTripHistoryFilter(values url.Values) (domain.TripHistoryFilter, bool) {
	var filter domain.TripHistoryFilter
	if raw := values.Get("status"); raw != "" {
		status, ok := domain.NormalizeRideStatus(raw)
		if !ok {
			return domain.TripHistoryFilter{}, false
		}
		filter.Status = status
	}
	for key, target := range map[string]*time.Time{"from": &filter.CreatedFrom, "to": &filter.CreatedBefore} {
		raw := values.Get(key)
		if raw == "" {
			continue
		}
		parsed, err := time.Parse(time.RFC3339, raw)
		if err != nil {
			return domain.TripHistoryFilter{}, false
		}
		*target = parsed.UTC()
	}
	filter.Search = strings.TrimSpace(values.Get("q"))
	return filter, filter.Valid()
}

func filteredHistoryScope(base string, filter domain.TripHistoryFilter) string {
	if filter == (domain.TripHistoryFilter{}) {
		return base
	}
	sum := sha256.Sum256([]byte(strings.Join([]string{
		string(filter.Status),
		filter.CreatedFrom.Format(time.RFC3339Nano),
		filter.CreatedBefore.Format(time.RFC3339Nano),
		filter.Search,
	}, "\x00")))
	return base + ":" + hex.EncodeToString(sum[:8])
}

func (handler *Handler) selfIDParam(w http.ResponseWriter, r *http.Request, invalidMessage string) (int, bool) {
	actorID, ok := handler.identity(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized")
		return 0, false
	}
	targetID, ok := sharedrequest.ParsePositiveInt32Param(r, "id")
	if !ok {
		if invalidMessage != "" {
			response.Error(w, http.StatusBadRequest, invalidMessage)
			return 0, false
		}
		response.Error(w, http.StatusForbidden, "forbidden")
		return 0, false
	}
	if targetID != actorID {
		response.Error(w, http.StatusForbidden, "forbidden")
		return 0, false
	}
	return targetID, true
}

func (handler *Handler) PassengerRides(w http.ResponseWriter, r *http.Request) {
	targetID, ok := handler.selfIDParam(w, r, "")
	if !ok {
		return
	}
	filter, ok := parseTripHistoryFilter(r.URL.Query())
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid trip filter")
		return
	}
	scope := filteredHistoryScope("passenger-rides:"+strconv.Itoa(targetID), filter)
	page, err := sharedrequest.ParseCursorPagination(r.URL.Query(), 25, 100, scope)
	if err != nil {
		response.Error(w, http.StatusBadRequest, "invalid pagination")
		return
	}
	items, err := handler.service.PassengerRides(r.Context(), targetID, domain.TripHistoryQuery{
		Limit: page.Limit, Offset: page.Offset, BeforeCreatedAt: page.BeforeCreatedAt, BeforeID: page.BeforeID,
		TripHistoryFilter: filter,
	})
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Your trip history is temporarily unavailable.")
		return
	}
	writeRideHistoryPage(w, r, items, page, scope)
}

func (handler *Handler) PassengerActivitySummary(w http.ResponseWriter, r *http.Request) {
	targetID, ok := handler.selfIDParam(w, r, "")
	if !ok {
		return
	}
	summary, err := handler.service.PassengerActivitySummary(r.Context(), targetID)
	if err != nil {
		response.Error(w, http.StatusServiceUnavailable, "Passenger activity is temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, NewPassengerActivitySummaryResponse(summary))
}

func (handler *Handler) DriverStats(w http.ResponseWriter, r *http.Request) {
	driverID, ok := handler.selfIDParam(w, r, "invalid driver id")
	if !ok {
		return
	}
	stats, err := handler.service.DriverStats(r.Context(), driverID)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Driver statistics are temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, NewDriverStatsResponse(stats))
}

func (handler *Handler) DriverEarnings(w http.ResponseWriter, r *http.Request) {
	driverID, ok := handler.selfIDParam(w, r, "")
	if !ok {
		return
	}
	summary, err := handler.service.DriverEarnings(r.Context(), driverID)
	if err != nil {
		response.Error(w, http.StatusServiceUnavailable, "Driver earnings are temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, NewDriverEarningsResponse(summary))
}

func (handler *Handler) DriverTrips(w http.ResponseWriter, r *http.Request) {
	driverID, ok := handler.selfIDParam(w, r, "invalid driver id")
	if !ok {
		return
	}
	activeOnly := false
	defaultLimit := 25
	maxLimit := 100
	switch r.URL.Query().Get("scope") {
	case "", "all":
	case "active":
		activeOnly = true
		defaultLimit = 10
		maxLimit = 20
	default:
		response.Error(w, http.StatusBadRequest, "invalid trip scope")
		return
	}
	filter, ok := parseTripHistoryFilter(r.URL.Query())
	if !ok || (activeOnly && filter != (domain.TripHistoryFilter{})) {
		response.Error(w, http.StatusBadRequest, "invalid trip filter")
		return
	}
	scope := filteredHistoryScope("driver-trips:"+strconv.Itoa(driverID)+":"+strconv.FormatBool(activeOnly), filter)
	page, err := sharedrequest.ParseCursorPagination(r.URL.Query(), defaultLimit, maxLimit, scope)
	if err != nil {
		response.Error(w, http.StatusBadRequest, "invalid pagination")
		return
	}
	items, err := handler.service.DriverTrips(r.Context(), driverID, domain.TripHistoryQuery{
		Limit: page.Limit, Offset: page.Offset, BeforeCreatedAt: page.BeforeCreatedAt, BeforeID: page.BeforeID, ActiveOnly: activeOnly,
		TripHistoryFilter: filter,
	})
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Driver trip history is temporarily unavailable.")
		return
	}
	writeRideHistoryPage(w, r, items, page, scope)
}
