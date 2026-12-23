//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func TestRequireDriverVehicleReviewUnverifiesAndRetiresVehicleDocuments(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "driver_vehicle_review_it")
	if _, err := connection.Exec(ctx, `
CREATE TABLE users (
    id integer PRIMARY KEY,
    role text NOT NULL,
    is_verified boolean NOT NULL,
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE driver_documents (
    id integer PRIMARY KEY,
    driver_id integer NOT NULL,
    document_type text NOT NULL,
    status text NOT NULL,
    reviewed_at timestamptz,
    reviewed_by integer,
    rejection_reason text NOT NULL DEFAULT ''
);
INSERT INTO users (id, role, is_verified) VALUES (1, 'driver', true), (2, 'driver', true);
INSERT INTO driver_documents (id, driver_id, document_type, status, reviewed_at, reviewed_by) VALUES
    (1, 1, 'vehicle_registration', 'approved', now(), 9),
    (2, 1, 'vehicle_registration', 'pending', NULL, NULL),
    (3, 1, 'driver_license', 'approved', now(), 9),
    (4, 1, 'face_photo', 'approved', now(), 9),
    (5, 2, 'vehicle_registration', 'approved', now(), 9),
    (6, 1, 'vehicle_photo', 'approved', now(), 9),
    (7, 2, 'vehicle_photo', 'approved', now(), 9);`); err != nil {
		t.Fatalf("create driver review schema: %v", err)
	}

	if err := databasepostgres.New(connection).RequireDriverVehicleReview(ctx, 1); err != nil {
		t.Fatalf("require vehicle review: %v", err)
	}

	var verified bool
	if err := connection.QueryRow(ctx, "SELECT is_verified FROM users WHERE id = 1").Scan(&verified); err != nil {
		t.Fatal(err)
	}
	if verified {
		t.Fatal("the driver should need verification again")
	}
	rows, err := connection.Query(ctx, `
SELECT id, status, reviewed_at IS NOT NULL, reviewed_by IS NULL
FROM driver_documents ORDER BY id`)
	if err != nil {
		t.Fatal(err)
	}
	defer rows.Close()
	want := map[int]string{1: "rejected", 2: "rejected", 3: "approved", 4: "approved", 5: "approved", 6: "rejected", 7: "approved"}
	for rows.Next() {
		var id int
		var status string
		var reviewed, noReviewer bool
		if err := rows.Scan(&id, &status, &reviewed, &noReviewer); err != nil {
			t.Fatal(err)
		}
		if status != want[id] {
			t.Fatalf("document %d status = %s, want %s", id, status, want[id])
		}
		if (id == 1 || id == 2 || id == 6) && (!reviewed || !noReviewer) {
			t.Fatalf("retired document %d must carry a review time and no reviewer", id)
		}
	}
	if err := connection.QueryRow(ctx, "SELECT is_verified FROM users WHERE id = 2").Scan(&verified); err != nil {
		t.Fatal(err)
	}
	if !verified {
		t.Fatal("other drivers must be untouched")
	}
}
