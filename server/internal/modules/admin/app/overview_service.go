package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const onlineDriverWindow = 45 * time.Second

type OverviewReader interface {
	OverviewTotals(ctx context.Context, period domain.Period) (domain.OverviewTotals, error)
	OverviewBuckets(ctx context.Context, period domain.Period, bucket time.Duration) ([]domain.OverviewBucket, error)
	LiveCounts(ctx context.Context, onlineSince time.Time) (domain.LiveCounts, error)
}

type OverviewService struct {
	reader   OverviewReader
	location *time.Location
	now      func() time.Time
}

func NewOverviewService(reader OverviewReader, location *time.Location) *OverviewService {
	if location == nil {
		location = time.UTC
	}
	return &OverviewService{reader: reader, location: location, now: time.Now}
}

func (service *OverviewService) WithClock(now func() time.Time) *OverviewService {
	service.now = now
	return service
}

type overviewPlan struct {
	chart    domain.Period
	current  domain.Period
	previous domain.Period
	bucket   time.Duration
	label    func(time.Time) string
}

func planOverview(selected domain.OverviewRange, now time.Time, location *time.Location) overviewPlan {
	local := now.In(location)
	midnight := time.Date(local.Year(), local.Month(), local.Day(), 0, 0, 0, 0, location)
	day := 24 * time.Hour
	switch selected {
	case domain.OverviewSevenDays:
		start := midnight.AddDate(0, 0, -6)
		return overviewPlan{
			chart:    domain.Period{Start: start, End: midnight.AddDate(0, 0, 1)},
			current:  domain.Period{Start: start, End: now},
			previous: domain.Period{Start: start.Add(-7 * day), End: now.Add(-7 * day)},
			bucket:   day,
			label:    func(at time.Time) string { return at.In(location).Format("Mon") },
		}
	case domain.OverviewThirtyDays:
		start := midnight.AddDate(0, 0, -29)
		return overviewPlan{
			chart:    domain.Period{Start: start, End: midnight.AddDate(0, 0, 1)},
			current:  domain.Period{Start: start, End: now},
			previous: domain.Period{Start: start.Add(-30 * day), End: now.Add(-30 * day)},
			bucket:   6 * day,
			label:    func(at time.Time) string { return at.In(location).Format("Jan 2") },
		}
	default:
		return overviewPlan{
			chart:    domain.Period{Start: midnight, End: midnight.Add(day)},
			current:  domain.Period{Start: midnight, End: now},
			previous: domain.Period{Start: midnight.Add(-day), End: now.Add(-day)},
			bucket:   3 * time.Hour,
			label: func(at time.Time) string {
				local := at.In(location)
				return fmt.Sprintf("%02d–%02d", local.Hour(), (local.Hour()+3)%24)
			},
		}
	}
}

func (service *OverviewService) Overview(ctx context.Context, selected domain.OverviewRange) (domain.Overview, error) {
	if service == nil || service.reader == nil {
		return domain.Overview{}, fmt.Errorf("read overview: %w", errStoreNotConfigured)
	}
	now := service.now()
	plan := planOverview(selected, now, service.location)
	current, err := service.reader.OverviewTotals(ctx, plan.current)
	if err != nil {
		return domain.Overview{}, fmt.Errorf("read current overview totals: %w", err)
	}
	previous, err := service.reader.OverviewTotals(ctx, plan.previous)
	if err != nil {
		return domain.Overview{}, fmt.Errorf("read previous overview totals: %w", err)
	}
	buckets, err := service.reader.OverviewBuckets(ctx, plan.chart, plan.bucket)
	if err != nil {
		return domain.Overview{}, fmt.Errorf("read overview buckets: %w", err)
	}
	for index := range buckets {
		buckets[index].Label = plan.label(buckets[index].StartedAt)
	}
	live, err := service.reader.LiveCounts(ctx, now.Add(-onlineDriverWindow))
	if err != nil {
		return domain.Overview{}, fmt.Errorf("read live counts: %w", err)
	}
	return domain.Overview{
		Range:       selected,
		GeneratedAt: now,
		Current:     current,
		Previous:    previous,
		Buckets:     buckets,
		Live:        live,
	}, nil
}
