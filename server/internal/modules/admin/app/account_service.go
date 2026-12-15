package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type AccountReader interface {
	Account(ctx context.Context, id int) (domain.Account, error)
}

type AccountService struct{ reader AccountReader }

func NewAccountService(reader AccountReader) *AccountService {
	return &AccountService{reader: reader}
}

func (service *AccountService) Current(ctx context.Context, id int) (domain.Account, error) {
	if id <= 0 {
		return domain.Account{}, domain.ErrAccountNotFound
	}
	account, err := service.reader.Account(ctx, id)
	if err != nil {
		return domain.Account{}, fmt.Errorf("read admin account: %w", err)
	}
	return account, nil
}
