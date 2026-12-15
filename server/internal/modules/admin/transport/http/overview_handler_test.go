package http

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type overviewReaderStub struct{}

func (overviewReaderStub) OverviewTotals(context.Context, domain.Period) (domain.OverviewTotals, error) {
	return domain.OverviewTotals{Trips: 4, Completed: 3, RevenueAmount: 15000, TargetedBookings: 1}, nil
}

func (overviewReaderStub) OverviewBuckets(_ context.Context, period domain.Period, _ time.Duration) ([]domain.OverviewBucket, error) {
	return []domain.OverviewBucket{{StartedAt: period.Start, Trips: 4, RevenueAmount: 15000}}, nil
}

func (overviewReaderStub) LiveCounts(context.Context, time.Time) (domain.LiveCounts, error) {
	return domain.LiveCounts{ActiveRides: 1, OnlineDrivers: 2}, nil
}

func TestOverviewValidatesTheRangeAndReturnsTotals(t *testing.T) {
	handler := NewHandler(Services{Overview: adminapp.NewOverviewService(overviewReaderStub{}, time.UTC)})

	bad := httptest.NewRecorder()
	handler.Overview(bad, httptest.NewRequest(http.MethodGet, "/api/v1/admin/overview?range=year", nil))
	if bad.Code != http.StatusBadRequest {
		t.Fatalf("unknown range status = %d", bad.Code)
	}

	writer := httptest.NewRecorder()
	handler.Overview(writer, httptest.NewRequest(http.MethodGet, "/api/v1/admin/overview?range=7d", nil))
	if writer.Code != http.StatusOK {
		t.Fatalf("status = %d", writer.Code)
	}
	var body struct {
		Range   string `json:"range"`
		Current struct {
			Trips            int64 `json:"trips"`
			RevenueAmount    int64 `json:"revenue_amount"`
			TargetedBookings int64 `json:"targeted_bookings"`
		} `json:"current"`
		Buckets []struct {
			Label string `json:"label"`
			Trips int64  `json:"trips"`
		} `json:"buckets"`
		Live struct {
			OnlineDrivers int64 `json:"online_drivers"`
		} `json:"live"`
	}
	if err := json.Unmarshal(writer.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if body.Range != "7d" || body.Current.Trips != 4 || body.Current.RevenueAmount != 15000 ||
		body.Current.TargetedBookings != 1 || len(body.Buckets) != 1 || body.Buckets[0].Label == "" ||
		body.Live.OnlineDrivers != 2 {
		t.Fatalf("body = %s", writer.Body.String())
	}
}
