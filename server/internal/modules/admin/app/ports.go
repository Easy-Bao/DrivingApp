package app

import (
	"context"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type StatsReader interface {
	Stats(ctx context.Context) (domain.Stats, error)
}

type Store interface {
	StatsReader
	AccountStore
	OperatorStore
	OverviewReader
	DocumentReader
	ApplicationReader
	UserStore
	TripReader
	SafetyStore
	PaymentStore
	ReviewStore
	ReportStore
	AdminSetupStore
}
