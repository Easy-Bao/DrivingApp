//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func TestDeleteUnverifiedDriverRemovesOnlyUnusedNeverVerifiedDrivers(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "unverified_driver_it")
	if _, err := connection.Exec(ctx, `
CREATE TABLE users (
    id serial PRIMARY KEY,
    role text NOT NULL,
    is_verified boolean NOT NULL DEFAULT false,
    account_status text NOT NULL DEFAULT 'active'
);
CREATE TABLE driver_profiles (
    user_id integer NOT NULL UNIQUE REFERENCES users (id) ON DELETE CASCADE
);
CREATE TABLE rides (
    driver_id integer NOT NULL REFERENCES users (id) ON DELETE RESTRICT
);
CREATE TABLE driver_credit_accounts (
    driver_id integer PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE
);
CREATE TABLE driver_credit_entries (
    driver_id integer NOT NULL REFERENCES users (id) ON DELETE CASCADE
);
INSERT INTO users (id, role, is_verified, account_status) VALUES
    (1, 'driver', false, 'active'),
    (2, 'driver', true, 'active'),
    (3, 'driver', false, 'suspended'),
    (4, 'passenger', false, 'active'),
    (5, 'driver', false, 'active');
INSERT INTO driver_profiles (user_id) VALUES (1), (5);
INSERT INTO driver_credit_accounts (driver_id) VALUES (1);
INSERT INTO driver_credit_entries (driver_id) VALUES (1);
INSERT INTO rides (driver_id) VALUES (5);`); err != nil {
		t.Fatalf("create user schema: %v", err)
	}
	queries := databasepostgres.New(connection)

	rows, err := queries.DeleteUnverifiedDriver(ctx, 1)
	if err != nil || rows != 1 {
		t.Fatalf("delete unused unverified driver = %d, %v; want 1 row", rows, err)
	}
	var profiles int
	if err := connection.QueryRow(ctx, "SELECT count(*) FROM driver_profiles WHERE user_id = 1").Scan(&profiles); err != nil {
		t.Fatalf("count profiles: %v", err)
	}
	if profiles != 0 {
		t.Fatal("the driver profile should go with the account")
	}
	var credits int
	if err := connection.QueryRow(ctx, `
SELECT (SELECT count(*) FROM driver_credit_accounts WHERE driver_id = 1)
     + (SELECT count(*) FROM driver_credit_entries WHERE driver_id = 1)`).Scan(&credits); err != nil {
		t.Fatalf("count credits: %v", err)
	}
	if credits != 0 {
		t.Fatal("the welcome credits should go with the account")
	}

	for _, id := range []int32{2, 3, 4} {
		rows, err := queries.DeleteUnverifiedDriver(ctx, id)
		if err != nil || rows != 0 {
			t.Fatalf("delete user %d = %d, %v; want it kept", id, rows, err)
		}
	}

	if _, err := queries.DeleteUnverifiedDriver(ctx, 5); !pgutil.IsForeignKeyViolation(err) {
		t.Fatalf("delete driver with trips error = %v, want a foreign key violation", err)
	}
}
