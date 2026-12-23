package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const PaymentListLimit = 200

type PaymentStore interface {
	Settlements(ctx context.Context, view domain.SettlementView, settlementID int, query domain.ListQuery, limit int) ([]domain.Settlement, error)
	ResolveSettlement(ctx context.Context, settlementID, adminID int, resolution, note string, at time.Time) error
	WalletLedger(ctx context.Context, query domain.ListQuery, limit int) ([]domain.WalletLedgerEntry, error)
	DriverEarnings(ctx context.Context, query domain.ListQuery, limit int) ([]domain.DriverEarnings, error)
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

func (service *PaymentService) Settlements(
	ctx context.Context,
	view domain.SettlementView,
	query domain.ListQuery,
) (domain.ListPage[domain.Settlement], error) {
	if service == nil || service.store == nil {
		return domain.ListPage[domain.Settlement]{}, fmt.Errorf("list settlements: %w", errStoreNotConfigured)
	}
	settlements, err := service.store.Settlements(ctx, view, 0, query, PaymentListLimit+1)
	if err != nil {
		return domain.ListPage[domain.Settlement]{}, fmt.Errorf("list settlements: %w", err)
	}
	return domain.NewListPage(settlements, PaymentListLimit, func(settlement domain.Settlement) domain.ListCursor {
		return domain.ListCursor{At: settlement.CreatedAt, ID: int64(settlement.ID)}
	}), nil
}

func (service *PaymentService) Settlement(ctx context.Context, settlementID int) (domain.Settlement, error) {
	if service == nil || service.store == nil {
		return domain.Settlement{}, fmt.Errorf("load settlement: %w", errStoreNotConfigured)
	}
	if settlementID <= 0 {
		return domain.Settlement{}, domain.ErrSettlementNotFound
	}
	settlements, err := service.store.Settlements(ctx, domain.SettlementViewAll, settlementID, domain.ListQuery{}, 1)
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
	if service == nil || service.store == nil {
		return fmt.Errorf("resolve settlement: %w", errStoreNotConfigured)
	}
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

func (service *PaymentService) WalletLedger(
	ctx context.Context,
	query domain.ListQuery,
) (domain.ListPage[domain.WalletLedgerEntry], error) {
	if service == nil || service.store == nil {
		return domain.ListPage[domain.WalletLedgerEntry]{}, fmt.Errorf("list wallet ledger: %w", errStoreNotConfigured)
	}
	entries, err := service.store.WalletLedger(ctx, query, PaymentListLimit+1)
	if err != nil {
		return domain.ListPage[domain.WalletLedgerEntry]{}, fmt.Errorf("list wallet ledger: %w", err)
	}
	return domain.NewListPage(entries, PaymentListLimit, func(entry domain.WalletLedgerEntry) domain.ListCursor {
		return domain.ListCursor{At: entry.CreatedAt, ID: int64(entry.ID)}
	}), nil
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
