package app

import (
	"context"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

type RideReader interface {
	Get(ctx context.Context, id int) (domain.Ride, error)
}

type RideWriter interface {
	CreateRide(ctx context.Context, ride domain.Ride) (domain.Ride, error)
}

type PassengerActiveRideChecker interface {
	HasActivePassengerRide(ctx context.Context, passengerID int) (bool, error)
}

type RideStore interface {
	RideReader
	RideWriter
}

type RideLifecycleStore interface {
	RideReader
	AcceptRide(ctx context.Context, rideID, driverID int) (domain.Ride, error)
	MarkArrived(
		ctx context.Context,
		rideID, driverID int,
		currentStatus string,
		passengerWaitDuration time.Duration,
	) (domain.Ride, error)
	StartTrip(ctx context.Context, rideID, driverID int) (domain.Ride, error)
	CompleteTrip(ctx context.Context, rideID, driverID int) (domain.Ride, error)
	MarkPassengerNoShow(ctx context.Context, rideID, driverID int) (domain.Ride, error)
	UpdateStatus(
		ctx context.Context,
		rideID, actorID int,
		currentStatus, nextStatus string,
		transition domain.RideTransition,
	) (domain.Ride, error)
}

type CashSettlementStore interface {
	SettleCash(ctx context.Context, request domain.CashSettlementRequest) (domain.Ride, error)
}

type SafetyReportStore interface {
	CreateSafetyReport(ctx context.Context, report domain.SafetyReport) (domain.SafetyReport, error)
}

type LostItemStore interface {
	CreateLostItemReport(
		ctx context.Context,
		rideID, passengerID int,
		description string,
		completedAfter time.Time,
	) (domain.LostItemReport, error)
	LostItemReportForRide(ctx context.Context, rideID, userID int) (domain.LostItemReport, error)
	PendingDriverLostItemReports(ctx context.Context, driverID int) ([]domain.LostItemReport, error)
	RespondLostItemReport(
		ctx context.Context,
		reportID, driverID int,
		status domain.LostItemStatus,
		note string,
	) (domain.LostItemReport, error)
}

type CounterpartyReader interface {
	Counterparty(ctx context.Context, rideID, actorID int) (domain.Counterparty, error)
}

type RideHistoryReader interface {
	DriverTrips(ctx context.Context, driverID int, query domain.TripHistoryQuery) ([]domain.Ride, error)
	PassengerRides(ctx context.Context, passengerID int, query domain.TripHistoryQuery) ([]domain.Ride, error)
}

type RecentPassengerRidesReader interface {
	PassengerRecentRides(ctx context.Context, passengerID, limit int) ([]domain.Ride, error)
}

type PassengerActivityReader interface {
	PassengerActivitySummary(
		ctx context.Context,
		passengerID int,
		weekStart time.Time,
		weekEnd time.Time,
	) (domain.PassengerActivitySummary, error)
}

type DriverEarningsReader interface {
	DriverEarnings(ctx context.Context, driverID int, monthStart, monthEnd time.Time) ([]domain.DriverEarning, error)
}

type DriverStatisticsReader interface {
	DriverStats(ctx context.Context, driverID int, dayStart, dayEnd time.Time) (domain.DriverStats, error)
}

type DriverLocation struct {
	Latitude   float64
	Longitude  float64
	ObservedAt time.Time
}

type DriverLocationReader interface {
	ReadDriverLocation(ctx context.Context, driverID int) (DriverLocation, error)
}

type DriverLocationReaderFunc func(context.Context, int) (DriverLocation, error)

var _ DriverLocationReader = DriverLocationReaderFunc(nil)

func (reader DriverLocationReaderFunc) ReadDriverLocation(
	ctx context.Context,
	driverID int,
) (DriverLocation, error) {
	return reader(ctx, driverID)
}

type RouteMetrics struct {
	DistanceKm      float64
	DurationMinutes float64
}

type RouteProvider interface {
	CalculateRoute(ctx context.Context, originLatitude, originLongitude, destinationLatitude, destinationLongitude float64) (RouteMetrics, error)
}

type RouteProviderFunc func(context.Context, float64, float64, float64, float64) (RouteMetrics, error)

var _ RouteProvider = RouteProviderFunc(nil)

func (provider RouteProviderFunc) CalculateRoute(
	ctx context.Context,
	originLatitude float64,
	originLongitude float64,
	destinationLatitude float64,
	destinationLongitude float64,
) (RouteMetrics, error) {
	return provider(
		ctx,
		originLatitude,
		originLongitude,
		destinationLatitude,
		destinationLongitude,
	)
}

type RouteResolver func(
	ctx context.Context,
	pickupLatitude float64,
	pickupLongitude float64,
	dropoffLatitude float64,
	dropoffLongitude float64,
	distanceKm float64,
	durationMinutes float64,
) (RouteMetrics, error)

type EventPublisher interface {
	Publish(ctx context.Context, realtimeEvent RealtimeEvent) error
}

type RealtimeEvent = event.RealtimeEvent
