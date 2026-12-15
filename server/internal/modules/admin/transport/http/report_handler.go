package http

import (
	"errors"
	"math"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/go-chi/chi/v5"
)

func reportDay(value time.Time) string {
	if value.IsZero() {
		return ""
	}
	return value.Format(time.DateOnly)
}

func roundTo(value float64, places int) float64 {
	scale := math.Pow(10, float64(places))
	return math.Round(value*scale) / scale
}

func reportRows(report domain.Report) []map[string]any {
	switch report.Kind {
	case domain.ReportTrips:
		rows := make([]map[string]any, 0, len(report.Trips))
		for _, row := range report.Trips {
			rows = append(rows, map[string]any{
				"day": reportDay(row.Day), "requested": row.Requested, "completed": row.Completed,
				"cancelled": row.Cancelled, "distance_km": roundTo(row.DistanceKm, 1), "completed_fares": row.CompletedFares,
			})
		}
		return rows
	case domain.ReportRevenue:
		rows := make([]map[string]any, 0, len(report.Revenue))
		for _, row := range report.Revenue {
			rows = append(rows, map[string]any{
				"day": reportDay(row.Day), "completed": row.Completed, "paid": row.Paid, "gross_paid": row.GrossPaid,
				"commission": row.Commission, "driver_payout": row.DriverPayout, "unconfirmed": row.Unconfirmed,
			})
		}
		return rows
	case domain.ReportDrivers:
		rows := make([]map[string]any, 0, len(report.Drivers))
		for _, row := range report.Drivers {
			rows = append(rows, map[string]any{
				"driver_id": row.DriverID, "name": row.Name, "plate_number": row.PlateNumber,
				"completed": row.Completed, "driver_cancelled": row.DriverCancelled, "completed_fares": row.CompletedFares,
				"offers": row.Offers, "offers_won": row.OffersWon, "rating": roundTo(row.Rating, 2), "ratings": row.Ratings,
			})
		}
		return rows
	case domain.ReportRiders:
		rows := make([]map[string]any, 0, len(report.Riders))
		for _, row := range report.Riders {
			rows = append(rows, map[string]any{
				"cohort": reportDay(row.Cohort), "riders": row.Riders, "active_riders": row.ActiveRiders,
				"completed": row.Completed, "cancelled": row.Cancelled, "spend": row.Spend,
			})
		}
		return rows
	case domain.ReportCancellations:
		rows := make([]map[string]any, 0, len(report.Cancellations))
		for _, row := range report.Cancellations {
			rows = append(rows, map[string]any{
				"reason": row.Reason, "cancelled_by": row.CancelledBy, "responsibility": row.Responsibility,
				"cancellations": row.Cancellations, "lost_fares": row.LostFares,
			})
		}
		return rows
	case domain.ReportPeakHours:
		rows := make([]map[string]any, 0, len(report.PeakHours))
		for _, row := range report.PeakHours {
			rows = append(rows, map[string]any{
				"hour": row.Hour, "requested": row.Requested, "completed": row.Completed,
				"cancelled": row.Cancelled, "average_fare": int64(math.Round(row.AverageFare)),
			})
		}
		return rows
	default:
		rows := make([]map[string]any, 0, len(report.DocumentExpiry))
		for _, row := range report.DocumentExpiry {
			rows = append(rows, map[string]any{
				"month": reportDay(row.Month), "document_type": row.DocumentType, "documents": row.Documents,
			})
		}
		return rows
	}
}

func (handler *Handler) Report(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.reports == nil {
		response.Error(w, http.StatusInternalServerError, "Reports are temporarily unavailable.")
		return
	}
	kind, err := domain.ParseReportKind(chi.URLParam(r, "report"))
	if err != nil {
		response.Error(w, http.StatusNotFound, "This report was not found.")
		return
	}
	reportRange, err := domain.ParseReportRange(r.URL.Query().Get("range"))
	if err != nil {
		response.Error(w, http.StatusBadRequest, "range must be today, last-7-days, last-30-days or this-quarter")
		return
	}
	report, err := handler.reports.Report(r.Context(), kind, reportRange)
	if err != nil {
		if errors.Is(err, domain.ErrUnknownReport) {
			response.Error(w, http.StatusNotFound, "This report was not found.")
			return
		}
		response.Error(w, http.StatusInternalServerError, "Reports are temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, map[string]any{
		"report":   report.Kind,
		"range":    report.Window.Range,
		"from":     report.Window.Start.Format(time.RFC3339),
		"to":       report.Window.End.Format(time.RFC3339),
		"timezone": report.Window.Timezone,
		"rows":     reportRows(report),
	})
}
