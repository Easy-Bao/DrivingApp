package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const LostItemListLimit = 200

type LostItemStore interface {
	LostItemReports(ctx context.Context, limit int) ([]domain.LostItemReport, error)
}

type LostItemService struct {
	store LostItemStore
}

func NewLostItemService(store LostItemStore) *LostItemService {
	return &LostItemService{store: store}
}

// LostItemReports lists reports waiting on the driver first, then the newest answered ones.
func (service *LostItemService) LostItemReports(ctx context.Context) ([]domain.LostItemReport, bool, error) {
	if service == nil || service.store == nil {
		return nil, false, fmt.Errorf("list lost item reports: %w", errStoreNotConfigured)
	}
	reports, err := service.store.LostItemReports(ctx, LostItemListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list lost item reports: %w", err)
	}
	items, more := trimPage(reports, LostItemListLimit)
	return items, more, nil
}
