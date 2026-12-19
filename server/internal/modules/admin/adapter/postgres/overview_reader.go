package postgres

import (
	"context"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

var _ adminapp.OverviewReader = (*StatsReader)(nil)

func (reader *StatsReader) OverviewTotals(ctx context.Context, period domain.Period) (domain.OverviewTotals, error) {
	if err := reader.validate(); err != nil {
		return domain.OverviewTotals{}, err
	}
	row, err := reader.queries.GetAdminOverviewTotals(ctx, databasepostgres.GetAdminOverviewTotalsParams{
		PeriodStart: pgutil.ToTimestamptz(period.Start),
		PeriodEnd:   pgutil.ToTimestamptz(period.End),
	})
	if err != nil {
		return domain.OverviewTotals{}, fmt.Errorf("read overview totals: %w", err)
	}
	return domain.OverviewTotals{
		Trips:            row.Trips,
		Completed:        row.Completed,
		Cancelled:        row.Cancelled,
		Dispatching:      row.Dispatching,
		InProgress:       row.InProgress,
		RevenueAmount:    row.RevenueAmount,
		ActiveDrivers:    row.ActiveDrivers,
		TargetedBookings: row.TargetedBookings,
	}, nil
}

func (reader *StatsReader) OverviewBuckets(
	ctx context.Context,
	period domain.Period,
	bucket time.Duration,
) ([]domain.OverviewBucket, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ListAdminOverviewBuckets(ctx, databasepostgres.ListAdminOverviewBucketsParams{
		PeriodStart:   pgutil.ToTimestamptz(period.Start),
		PeriodEnd:     pgutil.ToTimestamptz(period.End),
		BucketSeconds: bucket.Seconds(),
	})
	if err != nil {
		return nil, fmt.Errorf("read overview buckets: %w", err)
	}
	buckets := make([]domain.OverviewBucket, 0, len(rows))
	for _, row := range rows {
		buckets = append(buckets, domain.OverviewBucket{
			StartedAt:     row.StartedAt.Time,
			Trips:         row.Trips,
			RevenueAmount: row.RevenueAmount,
		})
	}
	return buckets, nil
}

func (reader *StatsReader) LiveCounts(ctx context.Context, onlineSince time.Time) (domain.LiveCounts, error) {
	if err := reader.validate(); err != nil {
		return domain.LiveCounts{}, err
	}
	row, err := reader.queries.GetAdminLiveCounts(ctx, pgutil.ToTimestamptz(onlineSince))
	if err != nil {
		return domain.LiveCounts{}, fmt.Errorf("read live counts: %w", err)
	}
	return domain.LiveCounts{ActiveRides: row.ActiveRides, OnlineDrivers: row.OnlineDrivers}, nil
}
