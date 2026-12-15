package app

import (
	"context"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type overviewReaderSpy struct {
	totals  []domain.Period
	chart   domain.Period
	bucket  time.Duration
	since   time.Time
	buckets []domain.OverviewBucket
}

func (spy *overviewReaderSpy) OverviewTotals(_ context.Context, period domain.Period) (domain.OverviewTotals, error) {
	spy.totals = append(spy.totals, period)
	return domain.OverviewTotals{Trips: int64(len(spy.totals))}, nil
}

func (spy *overviewReaderSpy) OverviewBuckets(_ context.Context, period domain.Period, bucket time.Duration) ([]domain.OverviewBucket, error) {
	spy.chart = period
	spy.bucket = bucket
	var buckets []domain.OverviewBucket
	for at := period.Start; at.Before(period.End); at = at.Add(bucket) {
		buckets = append(buckets, domain.OverviewBucket{StartedAt: at})
	}
	spy.buckets = buckets
	return buckets, nil
}

func (spy *overviewReaderSpy) LiveCounts(_ context.Context, since time.Time) (domain.LiveCounts, error) {
	spy.since = since
	return domain.LiveCounts{ActiveRides: 2, OnlineDrivers: 1}, nil
}

func TestOverviewPeriodsFollowTheReportingDay(t *testing.T) {
	manila := time.FixedZone("Asia/Manila", 8*60*60)
	now := time.Date(2026, 12, 15, 10, 30, 0, 0, manila)

	for _, test := range []struct {
		name       string
		selected   domain.OverviewRange
		chartStart time.Time
		bucket     time.Duration
		buckets    int
		firstLabel string
		prevStart  time.Time
	}{
		{"today", domain.OverviewToday, time.Date(2026, 12, 15, 0, 0, 0, 0, manila), 3 * time.Hour, 8, "00–03", time.Date(2026, 12, 14, 0, 0, 0, 0, manila)},
		{"seven days", domain.OverviewSevenDays, time.Date(2026, 12, 9, 0, 0, 0, 0, manila), 24 * time.Hour, 7, "Wed", time.Date(2026, 12, 2, 0, 0, 0, 0, manila)},
		{"thirty days", domain.OverviewThirtyDays, time.Date(2026, 11, 16, 0, 0, 0, 0, manila), 6 * 24 * time.Hour, 5, "Nov 16", time.Date(2026, 10, 17, 0, 0, 0, 0, manila)},
	} {
		t.Run(test.name, func(t *testing.T) {
			spy := &overviewReaderSpy{}
			service := NewOverviewService(spy, manila).WithClock(func() time.Time { return now })

			overview, err := service.Overview(context.Background(), test.selected)
			if err != nil {
				t.Fatal(err)
			}
			if !spy.chart.Start.Equal(test.chartStart) || spy.bucket != test.bucket {
				t.Fatalf("chart = %v bucket %v", spy.chart, spy.bucket)
			}
			if len(overview.Buckets) != test.buckets || overview.Buckets[0].Label != test.firstLabel {
				t.Fatalf("buckets = %d first label %q", len(overview.Buckets), overview.Buckets[0].Label)
			}
			current, previous := spy.totals[0], spy.totals[1]
			if !current.Start.Equal(test.chartStart) || !current.End.Equal(now) {
				t.Fatalf("current period = %v", current)
			}
			if !previous.Start.Equal(test.prevStart) || current.End.Sub(current.Start) != previous.End.Sub(previous.Start) {
				t.Fatalf("previous period = %v", previous)
			}
			if !spy.since.Equal(now.Add(-45*time.Second)) || overview.Live.ActiveRides != 2 {
				t.Fatalf("live = %+v since %v", overview.Live, spy.since)
			}
		})
	}
}
