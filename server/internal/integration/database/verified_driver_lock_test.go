//go:build integration

package database_test

import (
	"context"
	"errors"
	"fmt"
	"testing"
	"time"

	driverpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/adapter/postgres"
	driverdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/user/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func seedLockDriver(t *testing.T, pool *pgxpool.Pool, number int, verified bool) int {
	t.Helper()
	var driverID int
	if err := pool.QueryRow(t.Context(), `
INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ('Juan D. Cruz', $1, $2, 'hash', 'driver', $3)
RETURNING id`,
		fmt.Sprintf("+63917000095%d", number), fmt.Sprintf("lock-driver-%d@example.test", number), verified,
	).Scan(&driverID); err != nil {
		t.Fatalf("create driver: %v", err)
	}
	t.Cleanup(func() {
		ctx := context.WithoutCancel(t.Context())
		for _, statement := range []string{
			"DELETE FROM driver_documents WHERE driver_id = $1",
			"DELETE FROM driver_profiles WHERE user_id = $1",
			"DELETE FROM users WHERE id = $1",
		} {
			if _, err := pool.Exec(ctx, statement, driverID); err != nil {
				t.Errorf("clean up driver: %v", err)
			}
		}
	})
	if _, err := pool.Exec(t.Context(), `
INSERT INTO driver_profiles (user_id, name, vehicle_type, plate_number)
VALUES ($1, 'Juan D. Cruz', 'Tricycle', 'ABC 123')`, driverID); err != nil {
		t.Fatalf("create driver profile: %v", err)
	}
	return driverID
}

func TestVerifiedDriverDetailsCannotChange(t *testing.T) {
	pool, err := pgxpool.New(t.Context(), requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	profiles, err := postgres.NewProfileRepository(postgres.ProfileRepositoryDependencies{Pool: pool})
	if err != nil {
		t.Fatal(err)
	}
	text := func(value string) *string { return &value }

	verifiedID := seedLockDriver(t, pool, 1, true)
	for name, patch := range map[string]domain.ProfilePatch{
		"name":    {Name: text("Pedro D. Cruz")},
		"vehicle": {VehicleType: text("Bao Bao")},
		"plate":   {PlateNumber: text("XYZ 987")},
	} {
		if _, err := profiles.Patch(t.Context(), verifiedID, patch); !errors.Is(err, domain.ErrDriverDetailsLocked) {
			t.Errorf("change %s of a verified driver: error = %v, want it locked", name, err)
		}
	}
	same, err := profiles.Patch(t.Context(), verifiedID, domain.ProfilePatch{PlateNumber: text("ABC 123")})
	if err != nil || same.PlateNumber != "ABC 123" {
		t.Fatalf("unchanged details = %+v, %v; want them accepted", same, err)
	}
	same.VehicleType = "Bao Bao"
	if _, err := profiles.Save(t.Context(), same); !errors.Is(err, domain.ErrDriverDetailsLocked) {
		t.Fatalf("save a changed vehicle: error = %v, want it locked", err)
	}

	newID := seedLockDriver(t, pool, 2, false)
	updated, err := profiles.Patch(t.Context(), newID, domain.ProfilePatch{
		Name: text("Pedro D. Cruz"), VehicleType: text("Bao Bao"), PlateNumber: text("ABCD 1234"),
	})
	if err != nil || updated.Name != "Pedro D. Cruz" || updated.VehicleType != "Bao Bao" || updated.PlateNumber != "ABCD 1234" {
		t.Fatalf("change before verification = %+v, %v", updated, err)
	}
	if _, err := profiles.Patch(t.Context(), newID, domain.ProfilePatch{Name: text("Pedro")}); !errors.Is(err, domain.ErrInvalidDriverName) {
		t.Fatalf("first name only: error = %v, want it refused", err)
	}
}

func TestApprovedDocumentOfAVerifiedDriverCannotBeReplaced(t *testing.T) {
	pool, err := pgxpool.New(t.Context(), requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	documents, err := driverpostgres.NewDocumentRepository(pool)
	if err != nil {
		t.Fatal(err)
	}
	upload := func(driverID int, step string) error {
		_, _, err := documents.Create(t.Context(), driverdomain.Document{
			DriverID: driverID, Type: driverdomain.DriverLicense, StorageKey: step, Status: driverdomain.Pending,
			ContentType: "image/png", SizeBytes: 10, ChecksumSHA256: _firstChecksum,
		})
		return err
	}
	inDays := func(days int) *time.Time {
		date := time.Now().UTC().AddDate(0, 0, days)
		return &date
	}

	for index, test := range []struct {
		name     string
		verified bool
		status   string
		expires  *time.Time
		want     error
	}{
		{"approved", true, "approved", nil, driverdomain.ErrDocumentLocked},
		{"approved for another year", true, "approved", inDays(365), driverdomain.ErrDocumentLocked},
		{"expiring soon", true, "approved", inDays(7), nil},
		{"expired", true, "approved", inDays(-1), nil},
		{"rejected", true, "rejected", nil, nil},
		{"approved before verification", false, "approved", nil, nil},
	} {
		driverID := seedLockDriver(t, pool, index+3, test.verified)
		if _, err := pool.Exec(t.Context(), `
INSERT INTO driver_documents (driver_id, document_type, storage_key, status, reviewed_at, expires_on)
VALUES ($1, 'driver_license', 'seed', $2, now(), $3)`, driverID, test.status, test.expires); err != nil {
			t.Fatalf("%s: seed document: %v", test.name, err)
		}
		if err := upload(driverID, test.name); !errors.Is(err, test.want) {
			t.Errorf("%s: upload error = %v, want %v", test.name, err, test.want)
		}
	}
}
