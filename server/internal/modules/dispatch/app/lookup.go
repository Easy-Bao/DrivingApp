package app

import (
	"context"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
)

type Assignment = domain.Assignment

type Lookup interface {
	ForRide(ctx context.Context, rideID string) (Assignment, bool, error)
	ForDriver(ctx context.Context, driverID string) ([]Assignment, error)
}

type Projection interface {
	Lookup
	Remember(driverID string, values []Assignment)
}

type CachedDriverLookup interface {
	ForDriverCached(ctx context.Context, driverID string) ([]Assignment, bool, error)
}
