package domain

import (
	"errors"
	"time"
)

var ErrInvalidOverviewRange = errors.New("overview range must be today, 7d or 30d")

type OverviewRange string

const (
	OverviewToday      OverviewRange = "today"
	OverviewSevenDays  OverviewRange = "7d"
	OverviewThirtyDays OverviewRange = "30d"
)

func ParseOverviewRange(raw string) (OverviewRange, error) {
	switch OverviewRange(raw) {
	case "", OverviewToday:
		return OverviewToday, nil
	case OverviewSevenDays:
		return OverviewSevenDays, nil
	case OverviewThirtyDays:
		return OverviewThirtyDays, nil
	default:
		return "", ErrInvalidOverviewRange
	}
}

type Period struct {
	Start time.Time
	End   time.Time
}

type OverviewTotals struct {
	Trips            int64
	Completed        int64
	Cancelled        int64
	Dispatching      int64
	InProgress       int64
	RevenueAmount    int64
	ActiveDrivers    int64
	TargetedBookings int64
}

type OverviewBucket struct {
	Label         string
	StartedAt     time.Time
	Trips         int64
	RevenueAmount int64
}

type LiveCounts struct {
	ActiveRides   int64
	OnlineDrivers int64
}

type Overview struct {
	Range       OverviewRange
	GeneratedAt time.Time
	Current     OverviewTotals
	Previous    OverviewTotals
	Buckets     []OverviewBucket
	Live        LiveCounts
}
