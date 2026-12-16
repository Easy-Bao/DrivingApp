package app

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
)

const (
	DefaultEntryPageSize = 20
	MaxEntryPageSize     = 50
)

var ErrServiceUnavailable = errors.New("driver credit service is unavailable")

type Store interface {
	Balance(ctx context.Context, driverID int) (int64, error)
	Entries(ctx context.Context, driverID int, beforeID int64, limit int) ([]domain.Entry, error)
}

type Service struct {
	store Store
}

func NewService(store Store) *Service {
	return &Service{store: store}
}

func (service *Service) Summary(ctx context.Context, driverID int) (domain.Summary, error) {
	if service == nil || service.store == nil {
		return domain.Summary{}, ErrServiceUnavailable
	}
	balance, err := service.store.Balance(ctx, driverID)
	if err != nil {
		return domain.Summary{}, fmt.Errorf("load driver credit summary: %w", err)
	}
	return domain.NewSummary(balance), nil
}

type EntryPage struct {
	Entries      []domain.Entry
	NextBeforeID int64
}

func (service *Service) Entries(ctx context.Context, driverID int, beforeID int64, limit int) (EntryPage, error) {
	if service == nil || service.store == nil {
		return EntryPage{}, ErrServiceUnavailable
	}
	if limit <= 0 {
		limit = DefaultEntryPageSize
	}
	limit = min(limit, MaxEntryPageSize)
	if beforeID < 0 {
		beforeID = 0
	}
	entries, err := service.store.Entries(ctx, driverID, beforeID, limit+1)
	if err != nil {
		return EntryPage{}, fmt.Errorf("load driver credit entries: %w", err)
	}
	page := EntryPage{Entries: entries}
	if len(entries) > limit {
		page.Entries = entries[:limit]
		page.NextBeforeID = page.Entries[limit-1].ID
	}
	return page, nil
}
