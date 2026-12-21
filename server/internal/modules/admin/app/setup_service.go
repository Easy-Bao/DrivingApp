package app

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type AdminSetupStore interface {
	AdminAccountExists(ctx context.Context) (bool, error)
	CreateFirstAdmin(ctx context.Context, setup domain.AdminSetup, passwordHash, requestID string) (int, error)
	CreateAdmin(ctx context.Context, actorID int, setup domain.AdminSetup, passwordHash, requestID string) (int, error)
}

type PasswordHasher func(password string) (string, error)

type SetupService struct {
	store AdminSetupStore
	hash  PasswordHasher
}

func NewSetupService(store AdminSetupStore, hash PasswordHasher) *SetupService {
	return &SetupService{store: store, hash: hash}
}

func (service *SetupService) SetupOpen(ctx context.Context) (bool, error) {
	if service == nil || service.store == nil {
		return false, errors.New("admin setup is not configured")
	}
	exists, err := service.store.AdminAccountExists(ctx)
	if err != nil {
		return false, fmt.Errorf("check admin setup: %w", err)
	}
	return !exists, nil
}

func (service *SetupService) CreateFirstAdmin(
	ctx context.Context,
	setup domain.AdminSetup,
	requestID string,
) (int, error) {
	if service == nil || service.store == nil || service.hash == nil {
		return 0, errors.New("admin setup is not configured")
	}
	passwordHash, err := service.hash(setup.Password)
	if err != nil {
		return 0, fmt.Errorf("hash admin password: %w", err)
	}
	id, err := service.store.CreateFirstAdmin(ctx, setup, passwordHash, requestID)
	if err != nil {
		return 0, fmt.Errorf("create first admin: %w", err)
	}
	return id, nil
}

// AddAdmin lets a signed-in admin create another admin account.
func (service *SetupService) AddAdmin(
	ctx context.Context,
	actorID int,
	setup domain.AdminSetup,
	requestID string,
) (int, error) {
	if service == nil || service.store == nil || service.hash == nil {
		return 0, errors.New("admin accounts are not configured")
	}
	if actorID <= 0 {
		return 0, errors.New("add admin: the acting admin is unknown")
	}
	passwordHash, err := service.hash(setup.Password)
	if err != nil {
		return 0, fmt.Errorf("hash admin password: %w", err)
	}
	id, err := service.store.CreateAdmin(ctx, actorID, setup, passwordHash, requestID)
	if err != nil {
		return 0, fmt.Errorf("add admin: %w", err)
	}
	return id, nil
}
