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
	TakeEnded(ctx context.Context, now time.Time, limit int) ([]domain.DriverSearch, error)
}

type DriverSearchDependencies struct {
	Store           DriverSearchStore
	HasDriverNearby func(ctx context.Context, latitude, longitude float64) (bool, error)
	NotifyNoDriver  func(passengerID int)
	Logger          *slog.Logger
}

// DriverSearchService finishes a nearby driver search for a passenger who left
// the app before it ended.
type DriverSearchService struct {
	store           DriverSearchStore
	hasDriverNearby func(ctx context.Context, latitude, longitude float64) (bool, error)
	notifyNoDriver  func(passengerID int)
	logger          *slog.Logger
	now             func() time.Time
}

func NewDriverSearchService(dependencies DriverSearchDependencies) *DriverSearchService {
	logger := dependencies.Logger
	if logger == nil {
		logger = slog.Default()
	}
	return &DriverSearchService{
		store:           dependencies.Store,
		hasDriverNearby: dependencies.HasDriverNearby,
		notifyNoDriver:  dependencies.NotifyNoDriver,
		logger:          logger,
		now:             time.Now,
	}
}

func (service *DriverSearchService) ready() bool {
	return service != nil && service.store != nil && service.hasDriverNearby != nil && service.notifyNoDriver != nil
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

// FinishEnded returns how many passengers were told that no driver is nearby.
func (service *DriverSearchService) FinishEnded(ctx context.Context) (int64, error) {
	if !service.ready() {
		return 0, ErrPersistenceUnavailable
	}
	now := service.now().UTC()
	searches, err := service.store.TakeEnded(ctx, now, _driverSearchBatchSize)
	if err != nil {
		return 0, fmt.Errorf("take ended driver searches: %w", err)
	}
	var notified int64
	var failures []error
	for _, search := range searches {
		if now.Sub(search.EndsAt) > _driverSearchStaleAge {
			service.logger.WarnContext(ctx, "drop stale driver search", "passenger_id", search.PassengerID)
			continue
		}
		found, lookupErr := service.hasDriverNearby(ctx, search.PickupLatitude, search.PickupLongitude)
		if lookupErr != nil {
			failures = append(failures, fmt.Errorf("look up drivers for passenger %d: %w", search.PassengerID, lookupErr))
			continue
		}
		if found {
			continue
		}
		service.notifyNoDriver(search.PassengerID)
		notified++
	}
	return notified, errors.Join(failures...)
}
