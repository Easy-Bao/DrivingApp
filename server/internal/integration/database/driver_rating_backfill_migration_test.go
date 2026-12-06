//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"
)

func TestDriverRatingBackfillMigrationRestoresReviewAverages(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "driver_rating_it")
	if _, err := connection.Exec(ctx, `
CREATE TABLE driver_profiles (
    user_id integer PRIMARY KEY,
    rating double precision NOT NULL DEFAULT 0,
    updated_at timestamptz
);
CREATE TABLE reviews (driver_id integer NOT NULL, rating double precision NOT NULL);
INSERT INTO driver_profiles (user_id, rating) VALUES (1, 3), (2, 4.8), (3, 0);
INSERT INTO reviews (driver_id, rating) VALUES (1, 4), (1, 5), (3, 2);`); err != nil {
		t.Fatalf("seed drifted driver ratings: %v", err)
	}

	if err := executeEmbeddedMigration(ctx, connection, "2026120601_driver_rating_backfill.up.sql"); err != nil {
		t.Fatalf("apply driver rating backfill: %v", err)
	}
	want := map[int]float64{1: 4.5, 2: 4.8, 3: 2}
	rows, err := connection.Query(ctx, "SELECT user_id, rating FROM driver_profiles")
	if err != nil {
		t.Fatalf("read backfilled ratings: %v", err)
	}
	defer rows.Close()
	for rows.Next() {
		var userID int
		var rating float64
		if err := rows.Scan(&userID, &rating); err != nil {
			t.Fatal(err)
		}
		if rating != want[userID] {
			t.Errorf("driver %d rating = %v, want %v", userID, rating, want[userID])
		}
	}
	if err := rows.Err(); err != nil {
		t.Fatal(err)
	}
	if err := executeEmbeddedMigration(ctx, connection, "2026120601_driver_rating_backfill.down.sql"); err != nil {
		t.Fatalf("roll back driver rating backfill: %v", err)
	}
}
