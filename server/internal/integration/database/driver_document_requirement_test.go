//go:build integration

package database_test

import (
	"context"
	"errors"
	"slices"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestDriverNeedsEveryDocumentToStartTakingRides(t *testing.T) {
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
	send := func(documentType, status string, expiresIn int) {
		t.Helper()
		if _, err := pool.Exec(ctx, `
INSERT INTO driver_documents (driver_id, document_type, storage_key, status, reviewed_at, created_at, expires_on)
VALUES ($3, $1, 'document', $2::text,
        CASE WHEN $2::text = 'pending' THEN NULL ELSE clock_timestamp() END, clock_timestamp(),
        CASE WHEN $4::int = 0 THEN NULL ELSE CURRENT_DATE + $4::int END)`,
			documentType, status, driverID, expiresIn,
		); err != nil {
			t.Fatalf("send %s %s: %v", status, documentType, err)
		}
	}
	setVerified := func(verified bool) {
		t.Helper()
		if _, err := pool.Exec(ctx, "UPDATE users SET is_verified = $2 WHERE id = $1", driverID, verified); err != nil {
			t.Fatal(err)
		}
	}
	takenOffline := func(step string, want bool) {
		t.Helper()
		driverIDs, err := profiles.TakeDriversWithoutDocumentsOffline(ctx)
		if err != nil || slices.Contains(driverIDs, driverID) != want {
			t.Fatalf("%s: taken offline = %v, %v; want driver %d included: %t", step, driverIDs, err, driverID, want)
		}
	}

	setOnline("nothing sent", profiles, true, domain.ErrDriverDocumentsRequired)
	setOnline("nothing sent, test drivers allowed", repository(true), true, nil)
	setOnline("already online with nothing sent", profiles, true, domain.ErrDriverDocumentsRequired)
	takenOffline("online with nothing sent", true)

	send("driver_license", "approved", 30)
	send("vehicle_registration", "approved", 0)
	send("vehicle_photo", "approved", 0)
	setOnline("only the photo is missing", profiles, true, domain.ErrDriverPhotoRequired)
	send("face_photo", "pending", 0)
	setOnline("photo in review", profiles, true, domain.ErrDriverDocumentsInReview)
	send("face_photo", "rejected", 0)
	setOnline("photo turned down", profiles, true, domain.ErrDriverPhotoRequired)
	send("face_photo", "approved", 0)
	setVerified(false)
	setOnline("account not verified", profiles, true, domain.ErrDriverDocumentsInReview)
	setVerified(true)
	setOnline("everything approved", profiles, true, nil)
	takenOffline("everything approved", false)

	send("driver_license", "pending", 0)
	setOnline("renewal in review while the current license is valid", profiles, true, nil)
	if _, err := pool.Exec(ctx, `
UPDATE driver_documents SET expires_on = CURRENT_DATE - 1
WHERE driver_id = $1 AND document_type = 'driver_license' AND status = 'approved'`, driverID); err != nil {
		t.Fatal(err)
	}
	if _, err := pool.Exec(ctx, `
INSERT INTO rides (passenger_id, driver_id, status, fare_amount, pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name)
VALUES ($1, $2, 'in_transit', 50, 14, 121, 'A', 14.1, 121.1, 'B')`, riderID, driverID); err != nil {
		t.Fatalf("start ride: %v", err)
	}
	setOnline("license expired during a ride", profiles, true, nil)
	takenOffline("license expired during a ride", false)
	if _, err := pool.Exec(ctx, "UPDATE rides SET status = 'cancelled' WHERE driver_id = $1", driverID); err != nil {
		t.Fatal(err)
	}
	setOnline("license expired after the ride", profiles, true, domain.ErrDriverDocumentsInReview)
	takenOffline("license expired after the ride", true)
	takenOffline("already offline", false)

	var notices int
	if err := pool.QueryRow(ctx,
		"SELECT count(*) FROM notifications WHERE user_id = $1 AND title = $2", driverID, domain.DocumentsLapsedTitle,
	).Scan(&notices); err != nil || notices != 2 {
		t.Fatalf("offline notices = %d, %v; want 2", notices, err)
	}
	profile, err := profiles.Get(ctx, driverID)
	if err != nil || profile.IsOnline {
		t.Fatalf("driver online = %t, %v; want offline", profile.IsOnline, err)
	}
}
