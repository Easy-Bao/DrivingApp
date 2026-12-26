package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const PaymentListLimit = 200

type PaymentStore interface {
	DriverEarnings(ctx context.Context, query domain.ListQuery, limit int) ([]domain.DriverEarnings, error)
}

type PaymentService struct {
	store PaymentStore
}

func NewPaymentService(store PaymentStore) *PaymentService {
	return &PaymentService{store: store}
}

func (service *PaymentService) DriverEarnings(
	ctx context.Context,
	query domain.ListQuery,
) (domain.ListPage[domain.DriverEarnings], error) {
	if service == nil || service.store == nil {
		return domain.ListPage[domain.DriverEarnings]{}, fmt.Errorf("list driver earnings: %w", errStoreNotConfigured)
	}
	earnings, err := service.store.DriverEarnings(ctx, query, PaymentListLimit+1)
	if err != nil {
		return domain.ListPage[domain.DriverEarnings]{}, fmt.Errorf("list driver earnings: %w", err)
	}
	return domain.NewListPage(earnings, PaymentListLimit, domain.DriverEarnings.ListCursor), nil
}
