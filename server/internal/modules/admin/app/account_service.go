package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type AccountReader interface {
	Account(ctx context.Context, id int) (domain.Account, error)
}

type AccountStore interface {
	AccountReader
	UpdateAccountName(ctx context.Context, id int, name string) error
}

type AccountService struct{ store AccountStore }

func NewAccountService(store AccountStore) *AccountService {
	return &AccountService{store: store}
}

func (service *AccountService) Current(ctx context.Context, id int) (domain.Account, error) {
	if service == nil || service.store == nil {
		return domain.Account{}, fmt.Errorf("read admin account: %w", errStoreNotConfigured)
	}
	if id <= 0 {
		return domain.Account{}, domain.ErrAccountNotFound
	}
	account, err := service.store.Account(ctx, id)
	if err != nil {
		return domain.Account{}, fmt.Errorf("read admin account: %w", err)
	}
	return account, nil
}

func (service *AccountService) Rename(ctx context.Context, id int, rawName string) (domain.Account, error) {
	if service == nil || service.store == nil {
		return domain.Account{}, fmt.Errorf("rename admin account: %w", errStoreNotConfigured)
	}
	if id <= 0 {
		return domain.Account{}, domain.ErrAccountNotFound
	}
	name, err := domain.NewAccountName(rawName)
	if err != nil {
		return domain.Account{}, err
	}
	if err := service.store.UpdateAccountName(ctx, id, name); err != nil {
		return domain.Account{}, fmt.Errorf("rename admin account: %w", err)
	}
	return service.Current(ctx, id)
}
