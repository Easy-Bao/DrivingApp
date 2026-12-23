//go:build integration

package database_test

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestDriverPhotoIsSharedWhileOnlineOrThroughATripOrLiveOffer(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool, err := pgxpool.New(ctx, requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	account := func(name, phone, role string) int {
		t.Helper()
		var id int
		if err := pool.QueryRow(ctx, `
INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ($1::text, $2, $1::text || '@example.test', 'hash', $3, true)
RETURNING id`, name, phone, role).Scan(&id); err != nil {
			t.Fatalf("create %s: %v", role, err)
		}
		return id
	}
	driverID := account("shared-photo-driver", "+639170000951", "driver")
	passengerID := account("shared-photo-rider", "+639170000952", "passenger")
	exec := func(statement string, arguments ...any) {
		t.Helper()
		if _, err := pool.Exec(ctx, statement, arguments...); err != nil {
			t.Fatal(err)
		}
	}
	t.Cleanup(func() {
		cleanupCtx := context.WithoutCancel(ctx)
		for _, statement := range []string{
			"DELETE FROM rides WHERE driver_id = $1 OR passenger_id = $2",
			"DELETE FROM bid_sessions WHERE passenger_id = $2 OR target_driver_id = $1",
			"DELETE FROM driver_documents WHERE driver_id = $1 OR driver_id = $2",
			"DELETE FROM users WHERE id IN ($1, $2)",
		} {
			if _, err := pool.Exec(cleanupCtx, statement, driverID, passengerID); err != nil {
				t.Errorf("clean up: %v", err)
			}
		}
	})
	documents, err := postgres.NewDocumentRepository(pool)
	if err != nil {
		t.Fatal(err)
	}
	shared := func(step, wantKey string) {
		t.Helper()
		photo, err := documents.DriverPhotoForPassenger(ctx, driverID, passengerID)
		if wantKey == "" {
			if !errors.Is(err, domain.ErrDocumentNotFound) {
				t.Fatalf("%s: photo = %q, %v; want none", step, photo.StorageKey, err)
			}
			return
		}
		if err != nil || photo.StorageKey != wantKey {
			t.Fatalf("%s: photo = %q, %v; want %q", step, photo.StorageKey, err, wantKey)
		}
	}
	photo := func(key, documentType, status string) {
		t.Helper()
		exec(`
INSERT INTO driver_documents (driver_id, document_type, storage_key, status, reviewed_at, created_at)
VALUES ($1, $2, $3, $4::text, CASE WHEN $4::text = 'pending' THEN NULL ELSE clock_timestamp() END, clock_timestamp())`,
			driverID, documentType, key, status)
	}

	photo("face", "face_photo", "approved")
	photo("license", "driver_license", "approved")
	shared("no trip and no offer", "")

	exec(`
INSERT INTO driver_profiles (user_id, name, vehicle_type, plate_number, is_online, online_last_seen_at)
VALUES ($1, 'Shared Photo', 'Tricycle', 'PHOTO951', true, CURRENT_TIMESTAMP)`, driverID)
	shared("online now", "face")
	exec("UPDATE driver_profiles SET online_last_seen_at = CURRENT_TIMESTAMP - interval '10 minutes' WHERE user_id = $1", driverID)
	shared("not seen for a while", "")
	exec("UPDATE driver_profiles SET is_online = false, online_last_seen_at = CURRENT_TIMESTAMP WHERE user_id = $1", driverID)
	shared("offline", "")
	exec("UPDATE driver_profiles SET is_online = true WHERE user_id = $1", driverID)
	exec("UPDATE users SET account_status = 'suspended' WHERE id = $1", driverID)
	shared("online but suspended", "")
	exec("UPDATE users SET account_status = 'active' WHERE id = $1", driverID)
	exec("UPDATE driver_profiles SET is_online = false WHERE user_id = $1", driverID)

	var sessionID int
	if err := pool.QueryRow(ctx, `
INSERT INTO bid_sessions (passenger_id, pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name, distance_km, duration_minutes, offered_fare, status, expires_at)
VALUES ($1, 14, 121, 'A', 14.1, 121.1, 'B', 2, 5, 50, 'open', CURRENT_TIMESTAMP + interval '5 minutes')
RETURNING id`, passengerID).Scan(&sessionID); err != nil {
		t.Fatalf("open session: %v", err)
	}
	shared("search without an offer", "")
	exec("INSERT INTO bid_offers (session_id, driver_id, proposed_fare) VALUES ($1, $2, 60)", sessionID, driverID)
	shared("live offer", "face")
	exec("UPDATE bid_offers SET status = 'rejected' WHERE session_id = $1", sessionID)
	shared("declined offer", "")

	exec(`
INSERT INTO rides (passenger_id, driver_id, status, fare_amount, pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name)
VALUES ($1, $2, 'accepted', 50, 14, 121, 'A', 14.1, 121.1, 'B')`, passengerID, driverID)
	shared("trip", "face")
	photo("new face", "face_photo", "pending")
	shared("newer photo still in review", "face")
}
