package domain

import "time"

type LostItemStatus string

const (
	LostItemPending  LostItemStatus = "pending"
	LostItemFound    LostItemStatus = "found"
	LostItemNotFound LostItemStatus = "not_found"
)

// LostItemReport is a rider's report of something left in a driver's vehicle, with the driver's answer.
type LostItemReport struct {
	ID          int
	RideID      int
	Reference   string
	Description string
	Status      LostItemStatus
	DriverNote  string
	ReportedAt  time.Time
	RespondedAt *time.Time
	Rider       TripParty
	Driver      TripParty
	Pickup      string
	Dropoff     string
}
