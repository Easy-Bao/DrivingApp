//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func TestMarkDriverVerifiedWhenDocumentsApprovedRequiresLatestApprovals(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "driver_verification_it")
	if _, err := connection.Exec(ctx, `
CREATE TABLE users (
    id integer PRIMARY KEY,
    role text NOT NULL,
    is_verified boolean NOT NULL,
    account_status text NOT NULL DEFAULT 'active',
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE driver_documents (
    id integer PRIMARY KEY,
    driver_id integer NOT NULL,
    document_type text NOT NULL,
    status text NOT NULL,
    expires_on date,
    created_at timestamptz NOT NULL
);
INSERT INTO users (id, role, is_verified, account_status) VALUES
    (1, 'driver', false, 'active'),
    (2, 'driver', false, 'active'),
    (3, 'passenger', false, 'active'),
    (4, 'driver', false, 'suspended'),
    (5, 'driver', false, 'active'),
    (6, 'driver', false, 'active');`); err != nil {
		t.Fatalf("create driver verification schema: %v", err)
	}

	base := time.Now().UTC().Add(-time.Hour)
	if _, err := connection.Exec(ctx, `
INSERT INTO driver_documents (id, driver_id, document_type, status, created_at) VALUES
    (1, 1, 'driver_license', 'rejected', $1),
    (2, 1, 'driver_license', 'approved', $2),
    (3, 1, 'vehicle_registration', 'approved', $1),
    (4, 1, 'vehicle_insurance', 'approved', $1),
    (5, 1, 'government_id', 'approved', $1),
    (6, 2, 'driver_license', 'approved', $1),
    (7, 2, 'driver_license', 'pending', $2),
    (8, 2, 'vehicle_registration', 'approved', $1),
    (9, 2, 'vehicle_insurance', 'approved', $1),
    (10, 2, 'government_id', 'approved', $1),
    (11, 3, 'driver_license', 'approved', $1),
    (12, 3, 'vehicle_registration', 'approved', $1),
    (13, 3, 'vehicle_insurance', 'approved', $1),
    (14, 3, 'government_id', 'approved', $1),
    (15, 4, 'driver_license', 'approved', $1),
    (16, 4, 'vehicle_registration', 'approved', $1),
    (17, 4, 'vehicle_insurance', 'approved', $1),
    (18, 4, 'government_id', 'approved', $1);`, base, base.Add(time.Minute)); err != nil {
		t.Fatalf("seed driver documents: %v", err)
	}

	if _, err := connection.Exec(ctx, `
INSERT INTO driver_documents (id, driver_id, document_type, status, expires_on, created_at)
SELECT driver_id * 10 + position, driver_id, document_type, 'approved',
       CASE WHEN position = 1 THEN CURRENT_DATE + driver_id - 6 END, $1
FROM unnest(ARRAY[5, 6]) AS driver_id,
     unnest(ARRAY['driver_license', 'vehicle_registration', 'vehicle_insurance', 'government_id'])
         WITH ORDINALITY AS required(document_type, position);`, base); err != nil {
		t.Fatalf("seed expiring driver documents: %v", err)
	}

	queries := databasepostgres.New(connection)
	required := []string{"driver_license", "vehicle_registration", "vehicle_insurance", "government_id"}
	cases := []struct {
		name     string
		driverID int32
		want     int64
	}{
		{name: "latest approvals verify the driver", driverID: 1, want: 1},
		{name: "a newer pending upload holds verification", driverID: 2, want: 0},
		{name: "passenger accounts are never verified by documents", driverID: 3, want: 0},
		{name: "a suspended driver is not verified", driverID: 4, want: 0},
		{name: "an expired approval does not count", driverID: 5, want: 0},
		{name: "an approval counts on its last day", driverID: 6, want: 1},
		{name: "an already verified driver is left untouched", driverID: 1, want: 0},
	}
	for _, testCase := range cases {
		rows, err := queries.MarkDriverVerifiedWhenDocumentsApproved(
			ctx,
			databasepostgres.MarkDriverVerifiedWhenDocumentsApprovedParams{
				DriverID:      testCase.driverID,
				RequiredTypes: required,
			},
		)
		if err != nil {
			t.Fatalf("%s: mark driver verified: %v", testCase.name, err)
		}
		if rows != testCase.want {
			t.Fatalf("%s: rows = %d, want %d", testCase.name, rows, testCase.want)
		}
	}
}
