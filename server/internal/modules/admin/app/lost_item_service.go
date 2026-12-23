package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const LostItemListLimit = 200

type LostItemStore interface {
	LostItemReports(ctx context.Context, query domain.ListQuery, limit int) ([]domain.LostItemReport, error)
}

type LostItemService struct {
	store LostItemStore
}

func NewLostItemService(store LostItemStore) *LostItemService {
	return &LostItemService{store: store}
}

func (service *LostItemService) LostItemReports(
	ctx context.Context,
	query domain.ListQuery,
) (domain.ListPage[domain.LostItemReport], error) {
	if service == nil || service.store == nil {
		return domain.ListPage[domain.LostItemReport]{}, fmt.Errorf("list lost item reports: %w", errStoreNotConfigured)
	}
	reports, err := service.store.LostItemReports(ctx, query, LostItemListLimit+1)
	if err != nil {
		return domain.ListPage[domain.LostItemReport]{}, fmt.Errorf("list lost item reports: %w", err)
	}
	return domain.NewListPage(reports, LostItemListLimit, domain.LostItemReport.ListCursor), nil
}
