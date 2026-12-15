package domain

import (
	"errors"
	"strings"
	"time"
)

var (
	ErrUnknownReport      = errors.New("unknown report")
	ErrInvalidReportRange = errors.New("invalid report range")
)

type ReportRange string

const (
	ReportRangeToday       ReportRange = "today"
	ReportRangeLast7Days   ReportRange = "last-7-days"
	ReportRangeLast30Days  ReportRange = "last-30-days"
	ReportRangeThisQuarter ReportRange = "this-quarter"
)

func ParseReportRange(raw string) (ReportRange, error) {
	switch value := ReportRange(strings.ToLower(strings.TrimSpace(raw))); value {
	case "":
		return ReportRangeLast30Days, nil
	case ReportRangeToday, ReportRangeLast7Days, ReportRangeLast30Days, ReportRangeThisQuarter:
		return value, nil
	default:
		return "", ErrInvalidReportRange
	}
}

func (value ReportRange) Bounds(now time.Time, location *time.Location) (time.Time, time.Time) {
	local := now.In(location)
	today := time.Date(local.Year(), local.Month(), local.Day(), 0, 0, 0, 0, location)
	end := today.AddDate(0, 0, 1)
	switch value {
	case ReportRangeToday:
		return today, end
	case ReportRangeLast7Days:
		return today.AddDate(0, 0, -6), end
	case ReportRangeThisQuarter:
		firstMonth := time.Month((int(local.Month())-1)/3*3 + 1)
		return time.Date(local.Year(), firstMonth, 1, 0, 0, 0, 0, location), end
	default:
		return today.AddDate(0, 0, -29), end
	}
}

type ReportKind string

const (
	ReportTrips          ReportKind = "trips"
	ReportRevenue        ReportKind = "revenue"
	ReportDrivers        ReportKind = "drivers"
	ReportRiders         ReportKind = "riders"
	ReportCancellations  ReportKind = "cancellations"
	ReportPeakHours      ReportKind = "peak-hours"
	ReportDocumentExpiry ReportKind = "document-expiry"
)

func ParseReportKind(raw string) (ReportKind, error) {
	switch kind := ReportKind(strings.ToLower(strings.TrimSpace(raw))); kind {
	case ReportTrips, ReportRevenue, ReportDrivers, ReportRiders, ReportCancellations, ReportPeakHours, ReportDocumentExpiry:
		return kind, nil
	default:
		return "", ErrUnknownReport
	}
}

type ReportWindow struct {
	Range    ReportRange
	Start    time.Time
	End      time.Time
	Timezone string
}

type TripDayRow struct {
	Day            time.Time
	Requested      int64
	Completed      int64
	Cancelled      int64
	DistanceKm     float64
	CompletedFares int64
}

type RevenueDayRow struct {
	Day          time.Time
	Completed    int64
	Paid         int64
	GrossPaid    int64
	Commission   int64
	DriverPayout int64
	Unconfirmed  int64
}

type DriverPerformanceRow struct {
	DriverID        int
	Name            string
	PlateNumber     string
	Completed       int64
	DriverCancelled int64
	CompletedFares  int64
	Offers          int64
	OffersWon       int64
	Rating          float64
	Ratings         int64
}

type RiderCohortRow struct {
	Cohort       time.Time
	Riders       int64
	ActiveRiders int64
	Completed    int64
	Cancelled    int64
	Spend        int64
}

type CancellationRow struct {
	Reason         string
	CancelledBy    string
	Responsibility string
	Cancellations  int64
	LostFares      int64
}

type PeakHourRow struct {
	Hour        int
	Requested   int64
	Completed   int64
	Cancelled   int64
	AverageFare float64
}

type DocumentExpiryRow struct {
	Month        time.Time
	DocumentType string
	Documents    int64
}

type Report struct {
	Kind           ReportKind
	Window         ReportWindow
	Trips          []TripDayRow
	Revenue        []RevenueDayRow
	Drivers        []DriverPerformanceRow
	Riders         []RiderCohortRow
	Cancellations  []CancellationRow
	PeakHours      []PeakHourRow
	DocumentExpiry []DocumentExpiryRow
}
