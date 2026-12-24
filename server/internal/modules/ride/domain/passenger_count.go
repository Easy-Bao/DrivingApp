package domain

import "errors"

const (
	SeatsPerDriver          = 5
	MaxPassengersPerBooking = SeatsPerDriver
)

var ErrInvalidPassengerCount = errors.New("passenger count must be between one and five")

func ParsePassengerCount(value *int) (int, error) {
	if value == nil {
		return 1, nil
	}
	if *value < 1 || *value > MaxPassengersPerBooking {
		return 0, ErrInvalidPassengerCount
	}
	return *value, nil
}

func PassengerCountOrOne(value int) int {
	return max(value, 1)
}

func FreeSeats(seatsTaken int64) int32 {
	return int32(min(max(SeatsPerDriver-seatsTaken, 0), SeatsPerDriver))
}
