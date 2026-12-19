package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type StatsService struct{ reader StatsReader }

func NewStatsService(reader StatsReader) *StatsService {
	return &StatsService{reader: reader}
}

func (service *StatsService) Stats(ctx context.Context) (domain.Stats, error) {
	if service == nil || service.reader == nil {
		return domain.Stats{}, fmt.Errorf("read dashboard stats: %w", errStoreNotConfigured)
	}
	return service.reader.Stats(ctx)
}
