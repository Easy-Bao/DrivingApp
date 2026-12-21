//go:build integration

package database_test

import (
	"context"
	"errors"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

const (
	_firstChecksum  = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
	_secondChecksum = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
)

func TestDriverPhotoCannotServeTwoDocuments(t *testing.T) {
	pool, err := pgxpool.New(t.Context(), requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	var driverID int
	if err := pool.QueryRow(t.Context(), `
INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ('Reuse Driver', '+639170000931', 'reuse-driver@example.test', 'hash', 'driver', false)
RETURNING id`).Scan(&driverID); err != nil {
		t.Fatalf("create driver: %v", err)
	}
	t.Cleanup(func() {
		ctx := context.WithoutCancel(t.Context())
		_, _ = pool.Exec(ctx, "DELETE FROM driver_documents WHERE driver_id = $1", driverID)
		_, _ = pool.Exec(ctx, "DELETE FROM users WHERE id = $1", driverID)
	})
	repository, err := postgres.NewDocumentRepository(pool)
	if err != nil {
		t.Fatal(err)
	}
	send := func(documentType domain.Type, key, checksum string) (domain.Document, error) {
		document, _, err := repository.Create(t.Context(), domain.Document{
			DriverID: driverID, Type: documentType, StorageKey: key, Status: domain.Pending,
			ContentType: "image/png", SizeBytes: 10, ChecksumSHA256: checksum,
		})
		return document, err
	}

	license, err := send(domain.DriverLicense, "reuse-1", _firstChecksum)
	if err != nil {
		t.Fatalf("first upload: %v", err)
	}
	if _, err := send(domain.FacePhoto, "reuse-2", _firstChecksum); !errors.Is(err, domain.ErrDocumentReused) {
		t.Fatalf("same photo as another document: error = %v, want it refused", err)
	}
	if _, err := send(domain.FacePhoto, "reuse-3", _secondChecksum); err != nil {
		t.Fatalf("different photo: %v", err)
	}
	resent, err := send(domain.DriverLicense, "reuse-4", _firstChecksum)
	if err != nil || resent.ID == license.ID {
		t.Fatalf("same document again = %d, %v; want a replacement", resent.ID, err)
	}
	if _, err := pool.Exec(t.Context(),
		"UPDATE driver_documents SET status = 'rejected', reviewed_at = now() WHERE id = $1", resent.ID,
	); err != nil {
		t.Fatal(err)
	}
	if _, err := send(domain.VehicleRegistration, "reuse-5", _firstChecksum); err != nil {
		t.Fatalf("photo rejected under the wrong type: %v", err)
	}
}
