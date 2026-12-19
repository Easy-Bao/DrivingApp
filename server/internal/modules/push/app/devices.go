package app

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

var ErrPersistenceUnavailable = errors.New("push device persistence is unavailable")

type DeviceService struct {
	store DeviceStore
}

func NewDeviceService(store DeviceStore) *DeviceService {
	return &DeviceService{store: store}
}

func (service *DeviceService) Register(ctx context.Context, userID int, token, platform string) error {
	if service == nil || service.store == nil {
		return ErrPersistenceUnavailable
	}
	device, err := domain.NewDevice(userID, token, platform)
	if err != nil {
		return err
	}
	if err := service.store.SaveDevice(ctx, device, domain.MaxDevicesPerUser); err != nil {
		return fmt.Errorf("save push device: %w", err)
	}
	return nil
}

func (service *DeviceService) Unregister(ctx context.Context, userID int, token string) error {
	if service == nil || service.store == nil {
		return ErrPersistenceUnavailable
	}
	if userID <= 0 {
		return domain.ErrInvalidDevice
	}
	normalized, err := domain.NormalizeToken(token)
	if err != nil {
		return err
	}
	if err := service.store.RemoveDevice(ctx, userID, normalized); err != nil {
		return fmt.Errorf("remove push device: %w", err)
	}
	return nil
}
