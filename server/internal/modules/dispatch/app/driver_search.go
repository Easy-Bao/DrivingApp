package app

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/geo"
)

const (
	_driverSearchDuration  = 15 * time.Second
	_driverSearchStaleAge  = time.Minute
	_driverSearchBatchSize = 100
)

type DriverSearchStore interface {
	Save(ctx context.Context, search domain.DriverSearch) error
	Remove(ctx context.Context, passengerID int) error
	Running(ctx context.Context, limit int) ([]domain.DriverSearch, error)
	// Claim removes the search and reports whether this call removed it. It is
	// false when the passenger came back or started another search.
	Claim(ctx context.Context, search domain.DriverSearch) (bool, error)
}

type DriverSearchDependencies struct {
	Store             DriverSearchStore
	HasDriverNearby   func(ctx context.Context, latitude, longitude float64) (bool, error)
	NotifyDriverFound func(passengerID int)
	NotifyNoDriver    func(passengerID int)
	Logger            *slog.Logger
}

// DriverSearchService carries on a nearby driver search for a passenger who left
// the app before it had a result.
type DriverSearchService struct {
	store             DriverSearchStore
	hasDriverNearby   func(ctx context.Context, latitude, longitude float64) (bool, error)
	notifyDriverFound func(passengerID int)
	notifyNoDriver    func(passengerID int)
	logger            *slog.Logger
	now               func() time.Time
}

func NewDriverSearchService(dependencies DriverSearchDependencies) *DriverSearchService {
	logger := dependencies.Logger
	if logger == nil {
		logger = slog.Default()
	}
	return &DriverSearchService{
		store:             dependencies.Store,
		hasDriverNearby:   dependencies.HasDriverNearby,
		notifyDriverFound: dependencies.NotifyDriverFound,
		notifyNoDriver:    dependencies.NotifyNoDriver,
		logger:            logger,
		now:               time.Now,
	}
}

func (service *DriverSearchService) ready() bool {
	return service != nil && service.store != nil && service.hasDriverNearby != nil &&
		service.notifyDriverFound != nil && service.notifyNoDriver != nil
}

func (service *DriverSearchService) Continue(ctx context.Context, passengerID int, latitude, longitude float64) error {
	if !service.ready() {
		return ErrPersistenceUnavailable
	}
	if passengerID <= 0 || !geo.ValidCoordinates(latitude, longitude) {
		return domain.ErrInvalidDriverSearch
	}
	if err := service.store.Save(ctx, domain.DriverSearch{
		PassengerID:     passengerID,
		PickupLatitude:  latitude,
		PickupLongitude: longitude,
		EndsAt:          service.now().UTC().Add(_driverSearchDuration),
	}); err != nil {
		return fmt.Errorf("continue driver search: %w", err)
	}
	return nil
}

func (service *DriverSearchService) Stop(ctx context.Context, passengerID int) error {
	if !service.ready() {
		return ErrPersistenceUnavailable
	}
	if passengerID <= 0 {
		return domain.ErrInvalidDriverSearch
	}
	if err := service.store.Remove(ctx, passengerID); err != nil {
		return fmt.Errorf("stop driver search: %w", err)
	}
	return nil
}

// CheckRunning tells each passenger whose search has a result, and returns how
// many were told. A search with no driver nearby keeps running until it ends.
func (service *DriverSearchService) CheckRunning(ctx context.Context) (int64, error) {
	if !service.ready() {
		return 0, ErrPersistenceUnavailable
	}
	searches, err := service.store.Running(ctx, _driverSearchBatchSize)
	if err != nil {
		return 0, fmt.Errorf("list driver searches: %w", err)
	}
	now := service.now().UTC()
	var notified int64
	var failures []error
	for _, search := range searches {
		told, checkErr := service.check(ctx, search, now)
		if checkErr != nil {
			failures = append(failures, fmt.Errorf("check driver search of passenger %d: %w", search.PassengerID, checkErr))
		}
		if told {
			notified++
		}
	}
	return notified, errors.Join(failures...)
}

func (service *DriverSearchService) check(ctx context.Context, search domain.DriverSearch, now time.Time) (bool, error) {
	if now.Sub(search.EndsAt) > _driverSearchStaleAge {
		service.logger.WarnContext(ctx, "drop stale driver search", "passenger_id", search.PassengerID)
		_, err := service.store.Claim(ctx, search)
		return false, err
	}
	found, err := service.hasDriverNearby(ctx, search.PickupLatitude, search.PickupLongitude)
	if err != nil {
		return false, err
	}
	if !found && now.Before(search.EndsAt) {
		return false, nil
	}
	claimed, err := service.store.Claim(ctx, search)
	if err != nil || !claimed {
		return false, err
	}
	if found {
		service.notifyDriverFound(search.PassengerID)
	} else {
		service.notifyNoDriver(search.PassengerID)
	}
	return true, nil
}
