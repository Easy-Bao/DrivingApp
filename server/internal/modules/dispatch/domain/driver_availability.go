package domain

type OnlineDriver struct {
	ID                    int
	UserID                int
	Name                  string
	VehicleType           string
	PlateNumber           string
	Rating                float64
	OnboardPassengerCount int
}

type PublicDriverSummary struct {
	ID          int
	Name        string
	VehicleType string
	Rating      float64
}

// DriverRealtimeAccess decides what a driver's live connection may receive:
// Allowed covers account standing and verification, Online covers whether
// open ride requests in the shared pool are delivered.
type DriverRealtimeAccess struct {
	Allowed bool
	Online  bool
}
