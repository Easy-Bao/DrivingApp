package domain

import (
	"context"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"
)

// MaxTripHistorySearchLength bounds the free-text search in characters.
const MaxTripHistorySearchLength = 64

type TripHistoryQuery struct {
	Limit           int
	Offset          int
	ActiveOnly      bool
	BeforeCreatedAt time.Time
	BeforeID        int
	TripHistoryFilter
}

// TripHistoryFilter narrows a trip history page. Zero values mean no filter.
type TripHistoryFilter struct {
	// Status is empty, completed or cancelled.
	Status RideStatus
	// CreatedFrom is inclusive and CreatedBefore exclusive.
	CreatedFrom   time.Time
	CreatedBefore time.Time
	// Search matches the booking reference, pickup or dropoff name.
	Search string
}

// Valid reports whether the filter can be run.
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

// SearchPattern returns a case-insensitive contains pattern for the search
// text, with LIKE wildcards escaped, or an empty string when there is none.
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
