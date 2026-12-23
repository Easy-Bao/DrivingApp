//go:build integration

package database_test

import (
	"context"
	"slices"
	"testing"
	"time"

	adminpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

func walkAdminList[T any](
	t *testing.T,
	search string,
	fetch func(domain.ListQuery) ([]T, error),
	cursorOf func(T) domain.ListCursor,
) []int64 {
	t.Helper()
	var ids []int64
	cursor := ""
	for range 20 {
		query, err := domain.NewListQuery(cursor, search)
		if err != nil {
			t.Fatal(err)
		}
		rows, err := fetch(query)
		if err != nil {
			t.Fatal(err)
		}
		page := domain.NewListPage(rows, 1, cursorOf)
		for _, item := range page.Items {
			ids = append(ids, cursorOf(item).ID)
		}
		if !page.HasMore() {
			return ids
		}
		cursor = page.NextCursor
	}
	t.Fatalf("list did not end: %v", ids)
	return nil
}

func expectAdminOrder(t *testing.T, name string, got []int64, want ...int64) {
	t.Helper()
	if !slices.Equal(got, want) {
		t.Fatalf("%s = %v, want %v", name, got, want)
	}
}

func TestAdminBidSessionsPageAndSearch(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "admin_bid_sessions", "users", "booking_references", "bid_sessions", "bid_offers")
	if _, err := pool.Exec(ctx, `
INSERT INTO users(id,name,phone,email,password_hash,role)
SELECT id,'Rider '||id,'+63917000000'||id,'r'||id||'@example.test','x','passenger' FROM generate_series(1,4) id;
INSERT INTO bid_sessions(id,passenger_id,pickup_latitude,pickup_longitude,pickup_name,dropoff_latitude,dropoff_longitude,dropoff_name,distance_km,duration_minutes,offered_fare,status,expires_at,created_at) VALUES
(1,1,7.1,123.1,'Market',7.2,123.2,'Port',1,5,6000,'expired','2026-12-20 10:01:00+00','2026-12-20 10:00:00+00'),
(2,2,7.1,123.1,'Plaza',7.2,123.2,'Port',1,5,6000,'expired','2026-12-20 11:01:00+00','2026-12-20 11:00:00.123456+00'),
(3,3,7.1,123.1,'Plaza',7.2,123.2,'Port',1,5,6000,'cancelled','2026-12-20 11:01:00+00','2026-12-20 11:00:00.123456+00'),
(4,4,7.1,123.1,'Plaza',7.2,123.2,'100% Mart',1,5,6000,'open','2026-12-20 13:00:00+00','2026-12-20 09:00:00+00');`); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Date(2026, 12, 20, 12, 0, 0, 0, time.UTC)
	walk := func(view domain.BidSessionView, search string) []int64 {
		return walkAdminList(t, search, func(query domain.ListQuery) ([]domain.BidSession, error) {
			return reader.BidSessions(ctx, view, query, now, 2)
		}, func(session domain.BidSession) domain.ListCursor {
			return domain.ListCursor{At: session.CreatedAt, ID: int64(session.ID)}
		})
	}

	expectAdminOrder(t, "all", walk(domain.BidSessionViewAll, ""), 3, 2, 1, 4)
	expectAdminOrder(t, "open", walk(domain.BidSessionViewOpen, ""), 4)
	expectAdminOrder(t, "by place", walk(domain.BidSessionViewAll, "plaza"), 3, 2, 4)
	expectAdminOrder(t, "by rider", walk(domain.BidSessionViewAll, "rider 1"), 1)
	expectAdminOrder(t, "by number", walk(domain.BidSessionViewAll, "BID-2"), 2)
	expectAdminOrder(t, "percent sign", walk(domain.BidSessionViewAll, "0% m"), 4)
}
