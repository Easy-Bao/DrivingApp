package domain

import (
	"context"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"
)

const MaxTripHistorySearchLength = 64

type TripHistoryQuery struct {
	Limit           int
	Offset          int
	ActiveOnly      bool
	BeforeCreatedAt time.Time
	BeforeID        int
	TripHistoryFilter
}

type TripHistoryFilter struct {
	Status        RideStatus
	CreatedFrom   time.Time
	CreatedBefore time.Time
	Search        string
}

func (filter TripHistoryFilter) Valid() bool {
	switch filter.Status {
	case "", RideCompleted, RideCancelled:
	default:
		return false
	}
	if !filter.CreatedFrom.IsZero() && !filter.CreatedBefore.IsZero() &&
		!filter.CreatedFrom.Before(filter.CreatedBefore) {
		return false
	}
	if filter.Search != strings.TrimSpace(filter.Search) ||
		!utf8.ValidString(filter.Search) ||
		utf8.RuneCountInString(filter.Search) > MaxTripHistorySearchLength {
		return false
	}
	return !strings.ContainsFunc(filter.Search, unicode.IsControl)
}

func (filter TripHistoryFilter) SearchPattern() string {
	if filter.Search == "" {
		return ""
	}
	escaped := strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(filter.Search)
	return "%" + escaped + "%"
}

type RideHistoryReader interface {
	DriverTrips(ctx context.Context, driverID int, query TripHistoryQuery) ([]Ride, error)
	PassengerRides(ctx context.Context, passengerID int, query TripHistoryQuery) ([]Ride, error)
}

type RecentPassengerRidesReader interface {
	PassengerRecentRides(ctx context.Context, passengerID, limit int) ([]Ride, error)
}
