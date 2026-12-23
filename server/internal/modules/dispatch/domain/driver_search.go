package domain

import (
	"errors"
	"time"
)

var ErrInvalidDriverSearch = errors.New("invalid driver search")

type DriverSearch struct {
	PassengerID     int
	PickupLatitude  float64
	PickupLongitude float64
	EndsAt          time.Time
}
