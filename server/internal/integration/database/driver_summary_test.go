//go:build integration

package database_test

import (
	"context"
	"errors"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/review/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/review/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestDriverSummaryCountsCompletedRidesAndRatings(t *testing.T) {
	pool, err := pgxpool.New(t.Context(), requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	repository, err := postgres.NewReviewRepository(pool)
	if err != nil {
		t.Fatal(err)
	}
	driverID := seedLockDriver(t, pool, 8, true)
	var passengerID int
	if err := pool.QueryRow(t.Context(), `
INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ('Bea Santos', '+639170000969', 'summary-passenger@example.test', 'hash', 'passenger', true)
RETURNING id`).Scan(&passengerID); err != nil {
		t.Fatalf("create passenger: %v", err)
	}
	t.Cleanup(func() {
		ctx := context.WithoutCancel(t.Context())
		for _, statement := range []string{
			"DELETE FROM reviews WHERE passenger_id = $1",
			"DELETE FROM rides WHERE passenger_id = $1",
			"DELETE FROM users WHERE id = $1",
		} {
			if _, err := pool.Exec(ctx, statement, passengerID); err != nil {
				t.Errorf("clean up passenger: %v", err)
			}
		}
	})

	summary, err := repository.DriverSummary(t.Context(), driverID)
	if err != nil {
		t.Fatalf("DriverSummary() error = %v", err)
	}
	if summary.CompletedRides != 0 || summary.RatingCount != 0 || summary.AverageRating != 0 || !summary.IsVerified {
		t.Fatalf("new driver summary = %+v", summary)
	}

	for _, ride := range []struct {
		status string
		rating float64
	}{{"completed", 5}, {"completed", 4}, {"completed", 0}, {"cancelled", 0}} {
		var rideID int
		if err := pool.QueryRow(t.Context(), `
INSERT INTO rides (passenger_id, driver_id, status, fare_amount)
VALUES ($1, $2, $3, 1000) RETURNING id`, passengerID, driverID, ride.status).Scan(&rideID); err != nil {
			t.Fatalf("create ride: %v", err)
		}
		if ride.rating == 0 {
			continue
		}
		if _, err := pool.Exec(t.Context(), `
INSERT INTO reviews (ride_id, driver_id, passenger_id, rating) VALUES ($1, $2, $3, $4)`,
			rideID, driverID, passengerID, ride.rating); err != nil {
			t.Fatalf("create review: %v", err)
		}
	}
	summary, err = repository.DriverSummary(t.Context(), driverID)
	if err != nil {
		t.Fatalf("DriverSummary() error = %v", err)
	}
	if summary.CompletedRides != 3 || summary.RatingCount != 2 || summary.AverageRating != 4.5 || summary.DrivingSince.IsZero() {
		t.Fatalf("summary = %+v", summary)
	}

	if _, err := repository.DriverSummary(t.Context(), passengerID); !errors.Is(err, domain.ErrDriverNotFound) {
		t.Fatalf("passenger summary error = %v, want ErrDriverNotFound", err)
	}
	if _, err := pool.Exec(t.Context(), "UPDATE users SET account_status = 'suspended' WHERE id = $1", driverID); err != nil {
		t.Fatal(err)
	}
	if _, err := repository.DriverSummary(t.Context(), driverID); !errors.Is(err, domain.ErrDriverNotFound) {
		t.Fatalf("suspended driver error = %v, want ErrDriverNotFound", err)
	}
}
