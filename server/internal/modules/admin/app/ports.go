package app

import (
	"context"
	"errors"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

var errStoreNotConfigured = errors.New("admin store is not configured")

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
	AnnouncementStore
	LostItemStore
}
