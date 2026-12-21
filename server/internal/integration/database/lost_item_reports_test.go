//go:build integration

package database_test

import (
	"context"
	"os"
	"testing"
	"time"

	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func TestAdminLostItemReportsListWaitingReportsFirst(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()

	conn := openIsolatedSchemaConn(t, ctx, "admin_lost_items")
	if _, err := conn.Exec(ctx, `
CREATE TABLE users (id integer PRIMARY KEY, name text, phone text NOT NULL);
CREATE TABLE bid_sessions (id integer PRIMARY KEY, booking_reference text, UNIQUE(id,booking_reference));
INSERT INTO users VALUES (1,'Rider A','+639170000001'),(2,'Driver A','+639170000002'),(3,NULL,'+639170000003');`); err != nil {
		t.Fatal(err)
	}
	for _, name := range []string{"booking_references", "rides", "lost_item_reports"} {
		ddl, err := os.ReadFile("../../../db/schema/" + name + ".sql")
		if err != nil {
			t.Fatal(err)
		}
		if _, err := conn.Exec(ctx, string(ddl)); err != nil {
			t.Fatalf("create %s: %v", name, err)
		}
	}
	if _, err := conn.Exec(ctx, `
INSERT INTO rides(id,passenger_id,driver_id,status,fare_amount,created_at,pickup_name,dropoff_name)
SELECT id,CASE WHEN id = 3 THEN 3 ELSE 1 END,2,'completed',1000,'2026-12-20 10:00:00+00','Plaza','Port' FROM generate_series(1,3) id;
INSERT INTO lost_item_reports(id,ride_id,passenger_id,driver_id,description,status,driver_note,created_at,responded_at) OVERRIDING SYSTEM VALUE VALUES
(1,1,1,2,'Blue wallet','found','Kept it at the terminal.','2026-12-21 09:00:00+00','2026-12-21 10:00:00+00'),
(2,2,1,2,'Black umbrella','pending','','2026-12-20 09:00:00+00',NULL),
(3,3,3,2,'Phone charger','not_found','Checked the seats.','2026-12-21 11:00:00+00','2026-12-21 12:00:00+00');`); err != nil {
		t.Fatal(err)
	}

	rows, err := databasepostgres.New(conn).ListAdminLostItemReports(ctx, 10)
	if err != nil {
		t.Fatalf("list lost item reports: %v", err)
	}
	var order []int32
	for _, row := range rows {
		order = append(order, row.ID)
	}
	if len(order) != 3 || order[0] != 2 || order[1] != 3 || order[2] != 1 {
		t.Fatalf("order = %v, want [2 3 1]: waiting first, then newest answered", order)
	}
	waiting := rows[0]
	if waiting.PassengerName != "Rider A" || waiting.DriverPhone != "+639170000002" || waiting.PickupName != "Plaza" || waiting.RespondedAt.Valid {
		t.Fatalf("waiting row = %+v", waiting)
	}
	if rows[1].PassengerName != "" || rows[1].DriverNote != "Checked the seats." {
		t.Fatalf("a rider without a name must come back empty, got %+v", rows[1])
	}

	limited, err := databasepostgres.New(conn).ListAdminLostItemReports(ctx, 1)
	if err != nil || len(limited) != 1 || limited[0].ID != 2 {
		t.Fatalf("limited = %+v, %v", limited, err)
	}
}
