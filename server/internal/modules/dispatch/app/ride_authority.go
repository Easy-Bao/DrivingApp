package app

import (
	"context"

	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

type RideAuthority interface {
	Get(ctx context.Context, id int) (ridedomain.Ride, error)
	ActiveRidesForDriver(ctx context.Context, driverID int) ([]ridedomain.Ride, error)
}
