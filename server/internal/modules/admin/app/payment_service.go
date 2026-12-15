package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const PaymentListLimit = 200

type PaymentStore interface {
	Settlements(ctx context.Context, view domain.SettlementView, settlementID int, limit int) ([]domain.Settlement, error)
	ResolveSettlement(ctx context.Context, settlementID, adminID int, resolution, note string, at time.Time) error
	WalletLedger(ctx context.Context, limit int) ([]domain.WalletLedgerEntry, error)
	DriverEarnings(ctx context.Context, limit int) ([]domain.DriverEarnings, error)
}

type PaymentService struct {
	store PaymentStore
	now   func() time.Time
}

func NewPaymentService(store PaymentStore) *PaymentService {
	return &PaymentService{store: store, now: time.Now}
}

func (service *PaymentService) WithClock(now func() time.Time) *PaymentService {
	service.now = now
	return service
}

func trimPage[T any](items []T, limit int) ([]T, bool) {
	if len(items) > limit {
		return items[:limit], true
	}
	return items, false
}

func (service *PaymentService) Settlements(
	ctx context.Context,
	view domain.SettlementView,
) ([]domain.Settlement, bool, error) {
	settlements, err := service.store.Settlements(ctx, view, 0, PaymentListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list settlements: %w", err)
	}
	items, more := trimPage(settlements, PaymentListLimit)
	return items, more, nil
}

func (service *PaymentService) Settlement(ctx context.Context, settlementID int) (domain.Settlement, error) {
	if settlementID <= 0 {
		return domain.Settlement{}, domain.ErrSettlementNotFound
	}
	settlements, err := service.store.Settlements(ctx, domain.SettlementViewAll, settlementID, 1)
	if err != nil {
		return domain.Settlement{}, fmt.Errorf("load settlement: %w", err)
	}
	if len(settlements) == 0 {
		return domain.Settlement{}, domain.ErrSettlementNotFound
	}
	return settlements[0], nil
}

func (service *PaymentService) ResolveSettlement(
	ctx context.Context,
	settlementID int,
	adminID int,
	rawResolution string,
	rawNote string,
) error {
	if settlementID <= 0 {
		return domain.ErrSettlementNotFound
	}
	resolution, note, err := domain.NewSettlementResolution(rawResolution, rawNote)
	if err != nil {
		return err
	}
	if err := service.store.ResolveSettlement(ctx, settlementID, adminID, resolution, note, service.now().UTC()); err != nil {
		return fmt.Errorf("resolve settlement: %w", err)
	}
	return nil
}

func (service *PaymentService) WalletLedger(ctx context.Context) ([]domain.WalletLedgerEntry, bool, error) {
	entries, err := service.store.WalletLedger(ctx, PaymentListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list wallet ledger: %w", err)
	}
	items, more := trimPage(entries, PaymentListLimit)
	return items, more, nil
}

func (service *PaymentService) DriverEarnings(ctx context.Context) ([]domain.DriverEarnings, bool, error) {
	earnings, err := service.store.DriverEarnings(ctx, PaymentListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list driver earnings: %w", err)
	}
	items, more := trimPage(earnings, PaymentListLimit)
	return items, more, nil
}
