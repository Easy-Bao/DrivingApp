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

func TestAdminDriverEarningsPageAndSearch(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "admin_earnings", "users", "booking_references", "bid_sessions", "rides", "profiles")
	if _, err := pool.Exec(ctx, `
INSERT INTO users(id,name,phone,email,password_hash,role)
SELECT id,'Driver '||id,'+63917000000'||id,'d'||id||'@example.test','x',CASE WHEN id = 9 THEN 'passenger' ELSE 'driver' END FROM generate_series(1,9) id WHERE id <= 4 OR id = 9;
INSERT INTO rides(id,passenger_id,driver_id,status,fare_amount,created_at,completed_at) VALUES
(1,9,1,'completed',1000,'2026-12-20 10:00:00+00','2026-12-20 10:30:00.654321+00'),
(2,9,3,'completed',1000,'2026-12-21 10:00:00+00','2026-12-21 10:30:00+00'),
(3,9,3,'completed',2550,'2026-12-19 10:00:00+00','2026-12-19 10:30:00+00'),
(4,9,3,'cancelled',9000,'2026-12-21 11:00:00+00',NULL);`); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	walk := func(search string) []int64 {
		return walkAdminList(t, search, func(query domain.ListQuery) ([]domain.DriverEarnings, error) {
			return reader.DriverEarnings(ctx, query, 2)
		}, domain.DriverEarnings.ListCursor)
	}

	expectAdminOrder(t, "all", walk(""), 3, 1, 4, 2)
	expectAdminOrder(t, "by phone", walk("0000004"), 4)
	expectAdminOrder(t, "by number", walk("DRV-1"), 1)

	query, err := domain.NewListQuery("", "DRV-3")
	if err != nil {
		t.Fatal(err)
	}
	rows, err := reader.DriverEarnings(ctx, query, 2)
	if err != nil {
		t.Fatal(err)
	}
	if len(rows) != 1 || rows[0].CompletedTrips != 2 || rows[0].FaresAmount != 3550 {
		t.Fatalf("earnings = %+v, want 2 completed trips and 3550 in fares", rows)
	}
}

func TestAdminRevenueCountsApprovedTopUpsOnTheDayTheyWereApproved(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "admin_revenue", "users", "credit_top_ups")
	if _, err := pool.Exec(ctx, `
INSERT INTO users(id,name,phone,email,password_hash,role) VALUES (1,'Driver A','+639170000001','a@example.test','x','driver');
INSERT INTO credit_top_ups(reference,driver_id,amount,proof_storage_key,proof_content_type,status,rejection_reason,created_at,reviewed_at,price_amount,commission_amount) VALUES
('TU-AAAAAAA2',1,100,'a','image/png','approved','','2026-12-19 02:00:00+00','2026-12-20 02:00:00+00',8400,1400),
('TU-AAAAAAA3',1,200,'b','image/png','approved','','2026-12-20 03:00:00+00','2026-12-20 15:59:00+00',16800,2800),
('TU-AAAAAAA4',1,50,'c','image/png','approved','','2026-12-20 03:00:00+00','2026-12-20 16:01:00+00',4200,700),
('TU-AAAAAAA5',1,500,'d','image/png','rejected','Payment not received','2026-12-20 03:00:00+00','2026-12-20 05:00:00+00',42000,7000),
('TU-AAAAAAA6',1,500,'e','image/png','pending','','2026-12-20 03:00:00+00',NULL,42000,7000);`); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	rows, err := reader.RevenueByDay(ctx, domain.ReportWindow{
		Start:    time.Date(2026, 12, 19, 16, 0, 0, 0, time.UTC),
		End:      time.Date(2026, 12, 21, 16, 0, 0, 0, time.UTC),
		Timezone: "Asia/Manila",
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(rows) != 2 {
		t.Fatalf("revenue days = %+v, want 2", rows)
	}
	latest, first := rows[0], rows[1]
	if latest.Day.Day() != 21 || latest.TopUps != 1 || latest.PaidAmount != 4200 || latest.CommissionAmount != 700 {
		t.Fatalf("latest day = %+v", latest)
	}
	if first.Day.Day() != 20 || first.TopUps != 2 || first.Credits != 300 || first.PaidAmount != 25200 || first.CommissionAmount != 4200 {
		t.Fatalf("first day = %+v", first)
	}
}

func TestAdminLostItemReportsPageAndSearch(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "admin_lost_item_pages", "users", "booking_references", "bid_sessions", "rides", "lost_item_reports")
	if _, err := pool.Exec(ctx, `
INSERT INTO users(id,name,phone,email,password_hash,role) VALUES
(1,'Rider A','+639170000001','a@example.test','x','passenger'),(2,'Driver A','+639170000002','b@example.test','x','driver');
INSERT INTO rides(id,passenger_id,driver_id,status,fare_amount,created_at)
SELECT id,1,2,'completed',1000,'2026-12-20 10:00:00+00' FROM generate_series(1,5) id;
INSERT INTO lost_item_reports(id,ride_id,passenger_id,driver_id,description,status,driver_note,created_at,responded_at) OVERRIDING SYSTEM VALUE VALUES
(1,1,1,2,'Blue wallet','found','Kept it.','2026-12-21 09:00:00+00','2026-12-21 10:00:00+00'),
(2,2,1,2,'Black umbrella','pending','','2026-12-20 09:00:00+00',NULL),
(3,3,1,2,'Phone charger','not_found','Checked.','2026-12-21 11:00:00+00','2026-12-21 12:00:00+00'),
(4,4,1,2,'Red umbrella','pending','','2026-12-20 09:00:00+00',NULL),
(5,5,1,2,'Umbrella case','found','Kept it.','2026-12-19 09:00:00+00','2026-12-21 10:00:00+00');`); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	walk := func(search string) []int64 {
		return walkAdminList(t, search, func(query domain.ListQuery) ([]domain.LostItemReport, error) {
			return reader.LostItemReports(ctx, query, 2)
		}, domain.LostItemReport.ListCursor)
	}

	expectAdminOrder(t, "all", walk(""), 4, 2, 3, 1, 5)
	expectAdminOrder(t, "by item", walk("umbrella"), 4, 2, 5)
}

func TestAdminSafetyListsPageAndSearch(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "admin_safety_pages", "users", "booking_references", "bid_sessions", "rides", "ride_events", "ride_reports", "ride_safety_reviews")
	if _, err := pool.Exec(ctx, `
INSERT INTO users(id,name,phone,email,password_hash,role) VALUES
(1,'Rider A','+639170000001','a@example.test','x','passenger'),(2,'Driver A','+639170000002','b@example.test','x','driver');
INSERT INTO rides(id,passenger_id,driver_id,status,fare_amount,created_at,plate_number)
SELECT id,1,2,'completed',1000,'2026-12-20 10:00:00+00','PLT-'||id FROM generate_series(1,6) id;
INSERT INTO ride_reports(id,ride_id,reporter_id,reported_user_id,reporter_role,category,severity,description,status,created_at) VALUES
(1,1,1,2,'passenger','unsafe_driving','critical','Speeding','resolved','2026-12-21 09:00:00+00'),
(2,2,1,2,'passenger','unsafe_driving','standard','Phone in hand','submitted','2026-12-21 08:00:00+00'),
(3,3,1,2,'passenger','harassment','critical','Shouting','under_review','2026-12-20 09:00:00+00'),
(4,4,1,2,'passenger','route_issue','high','Long way','submitted','2026-12-21 10:00:00+00'),
(5,5,1,2,'passenger','route_issue','critical','Wrong way','submitted','2026-12-20 09:00:00+00'),
(6,6,1,2,'passenger','other','standard','Loud music','dismissed','2026-12-21 11:00:00+00');
INSERT INTO ride_events(id,ride_id,actor_id,event_type,from_status,to_status,reason,request_id,created_at) VALUES
(1,1,1,'ride.emergency_stopped','in_transit','cancelled','accident','r1','2026-12-21 09:00:00+00'),
(2,2,1,'ride.emergency_stopped','in_transit','cancelled','accident','r2','2026-12-20 09:00:00+00'),
(3,3,1,'ride.emergency_stopped','in_transit','cancelled','accident','r3','2026-12-20 09:00:00+00'),
(4,4,1,'ride.cancelled','in_transit','cancelled','','r4','2026-12-21 09:00:00+00');
INSERT INTO ride_emergency_reviews(event_id,summary,resolved_at) VALUES (1,'Safe','2026-12-21 10:00:00+00');`); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	reports := func(search string) []int64 {
		return walkAdminList(t, search, func(query domain.ListQuery) ([]domain.SafetyReport, error) {
			return reader.SafetyReports(ctx, query, 2)
		}, domain.SafetyReport.ListCursor)
	}
	stops := func(search string) []int64 {
		return walkAdminList(t, search, func(query domain.ListQuery) ([]domain.EmergencyStop, error) {
			return reader.EmergencyStops(ctx, query, 2)
		}, domain.EmergencyStop.ListCursor)
	}

	expectAdminOrder(t, "reports", reports(""), 5, 3, 4, 2, 1, 6)
	expectAdminOrder(t, "reports by category", reports("unsafe driving"), 2, 1)
	expectAdminOrder(t, "reports by number", reports("RPT-4"), 4)
	expectAdminOrder(t, "stops", stops(""), 3, 2, 1)
	expectAdminOrder(t, "stops by plate", stops("plt-2"), 2)
}
