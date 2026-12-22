//go:build integration

package database_test

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestDriverNeedsAFacePhotoToStartTakingRides(t *testing.T) {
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
	driverID := account("photo-driver", "+639170000941", "driver")
	riderID := account("photo-rider", "+639170000942", "passenger")
	t.Cleanup(func() {
		cleanupCtx := context.WithoutCancel(ctx)
		for _, statement := range []string{
			"DELETE FROM rides WHERE driver_id = $1",
			"DELETE FROM driver_documents WHERE driver_id = $1",
			"DELETE FROM driver_credit_accounts WHERE driver_id = $1",
			"DELETE FROM driver_profiles WHERE user_id = $1",
			"DELETE FROM users WHERE id = $1",
		} {
			if _, err := pool.Exec(cleanupCtx, statement, driverID); err != nil {
				t.Errorf("clean up driver: %v", err)
			}
		}
		if _, err := pool.Exec(cleanupCtx, "DELETE FROM users WHERE id = $1", riderID); err != nil {
			t.Errorf("clean up rider: %v", err)
		}
	})
	if _, err := pool.Exec(ctx, `
WITH profile AS (
    INSERT INTO driver_profiles (user_id, name, vehicle_type, plate_number)
    VALUES ($1, 'Photo Driver', 'Tricycle', 'PHOTO941')
)
INSERT INTO driver_credit_accounts (driver_id, balance) VALUES ($1, 100)`, driverID); err != nil {
		t.Fatalf("seed driver: %v", err)
	}
	repository := func(allowTestDrivers bool) *postgres.ProfileRepository {
		created, err := postgres.NewProfileRepository(postgres.ProfileRepositoryDependencies{
			Pool: pool, AllowUnverifiedTestDrivers: allowTestDrivers,
		})
		if err != nil {
			t.Fatal(err)
		}
		return created
	}
	profiles := repository(false)
	setOnline := func(step string, store *postgres.ProfileRepository, online bool, want error) {
		t.Helper()
		if _, err := store.UpdateOnlineStatus(ctx, driverID, driverID, online); !errors.Is(err, want) {
			t.Fatalf("%s: online=%t error = %v, want %v", step, online, err, want)
		}
	}
	photo := func(status string) {
		t.Helper()
		if _, err := pool.Exec(ctx, `
INSERT INTO driver_documents (driver_id, document_type, storage_key, status, reviewed_at, created_at)
VALUES ($2, 'face_photo', 'photo', $1::text,
        CASE WHEN $1::text = 'pending' THEN NULL ELSE clock_timestamp() END, clock_timestamp())`, status, driverID,
		); err != nil {
			t.Fatalf("add %s photo: %v", status, err)
		}
	}

	setOnline("no photo", profiles, true, domain.ErrDriverPhotoRequired)
	setOnline("no photo, test drivers allowed", repository(true), true, nil)
	setOnline("already online without a photo", profiles, true, domain.ErrDriverPhotoRequired)
	setOnline("going offline without a photo", profiles, false, nil)

	photo("pending")
	setOnline("photo in review", profiles, true, nil)
	setOnline("offline again", profiles, false, nil)
	photo("rejected")
	setOnline("photo turned down", profiles, true, domain.ErrDriverPhotoRequired)
	photo("approved")
	setOnline("photo approved", profiles, true, nil)

	photo("rejected")
	if _, err := pool.Exec(ctx, `
INSERT INTO rides (passenger_id, driver_id, status, fare_amount, pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name)
VALUES ($1, $2, 'in_transit', 50, 14, 121, 'A', 14.1, 121.1, 'B')`, riderID, driverID); err != nil {
		t.Fatalf("start ride: %v", err)
	}
	setOnline("during a ride", profiles, true, nil)
}
