package app

import (
	"context"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

type DeviceStore interface {
	SaveDevice(ctx context.Context, device domain.Device, keep int) error
	RemoveDevice(ctx context.Context, userID int, token string) error
}
