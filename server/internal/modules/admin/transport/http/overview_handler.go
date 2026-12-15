package http

import (
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type overviewTotalsResponse struct {
	Trips            int64 `json:"trips"`
	Completed        int64 `json:"completed"`
	Cancelled        int64 `json:"cancelled"`
	Dispatching      int64 `json:"dispatching"`
	InProgress       int64 `json:"in_progress"`
	RevenueAmount    int64 `json:"revenue_amount"`
	ActiveDrivers    int64 `json:"active_drivers"`
	TargetedBookings int64 `json:"targeted_bookings"`
}

type overviewBucketResponse struct {
	Label         string    `json:"label"`
	StartedAt     time.Time `json:"started_at"`
	Trips         int64     `json:"trips"`
	RevenueAmount int64     `json:"revenue_amount"`
}

type overviewResponse struct {
	Range       string                   `json:"range"`
	GeneratedAt time.Time                `json:"generated_at"`
	Current     overviewTotalsResponse   `json:"current"`
	Previous    overviewTotalsResponse   `json:"previous"`
	Buckets     []overviewBucketResponse `json:"buckets"`
	Live        struct {
		ActiveRides   int64 `json:"active_rides"`
		OnlineDrivers int64 `json:"online_drivers"`
	} `json:"live"`
}

func totalsResponse(totals domain.OverviewTotals) overviewTotalsResponse {
	return overviewTotalsResponse(totals)
}

func (handler *Handler) Overview(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.overview == nil {
		response.Error(w, http.StatusInternalServerError, "The overview is temporarily unavailable.")
		return
	}
	selected, err := domain.ParseOverviewRange(r.URL.Query().Get("range"))
	if err != nil {
		response.Error(w, http.StatusBadRequest, "Choose today, 7d or 30d.")
		return
	}
	overview, err := handler.overview.Overview(r.Context(), selected)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "The overview is temporarily unavailable.")
		return
	}
	body := overviewResponse{
		Range:       string(overview.Range),
		GeneratedAt: overview.GeneratedAt.UTC(),
		Current:     totalsResponse(overview.Current),
		Previous:    totalsResponse(overview.Previous),
		Buckets:     make([]overviewBucketResponse, 0, len(overview.Buckets)),
	}
	for _, bucket := range overview.Buckets {
		body.Buckets = append(body.Buckets, overviewBucketResponse{
			Label:         bucket.Label,
			StartedAt:     bucket.StartedAt.UTC(),
			Trips:         bucket.Trips,
			RevenueAmount: bucket.RevenueAmount,
		})
	}
	body.Live.ActiveRides = overview.Live.ActiveRides
	body.Live.OnlineDrivers = overview.Live.OnlineDrivers
	response.JSON(w, http.StatusOK, body)
}
