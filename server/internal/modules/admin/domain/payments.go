package domain

import "time"

type DriverEarnings struct {
	DriverID       int
	Name           string
	Phone          string
	PlateNumber    string
	AccountStatus  string
	CompletedTrips int64
	FaresAmount    int64
	LastTripAt     *time.Time
}

// Drivers without a trip sort last under a fixed time, which must match the earnings query.
func (earnings DriverEarnings) ListCursor() ListCursor {
	at := time.Unix(1, 0)
	if earnings.LastTripAt != nil {
		at = *earnings.LastTripAt
	}
	return ListCursor{At: at, ID: int64(earnings.DriverID)}
}
