package domain

import "time"

type LostItemStatus string

const (
	LostItemPending  LostItemStatus = "pending"
	LostItemFound    LostItemStatus = "found"
	LostItemNotFound LostItemStatus = "not_found"
)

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

// The rank must match the order of the lost item query: waiting reports come first.
func (report LostItemReport) ListCursor() ListCursor {
	rank := 0
	if report.Status == LostItemPending {
		rank = 1
	}
	return newRankedCursor(rank, report.ReportedAt, int64(report.ID))
}
