//go:build integration

package database_test

import (
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestReviewReportsTheDriverOnceTheLastDocumentIsApproved(t *testing.T) {
	pool, err := pgxpool.New(t.Context(), requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	repository, err := postgres.NewDocumentRepository(pool)
	if err != nil {
		t.Fatal(err)
	}
	driverID := seedLockDriver(t, pool, 9, false)

	required := domain.RequiredTypes()
	for index, documentType := range required {
		var id int
		if err := pool.QueryRow(t.Context(), `
INSERT INTO driver_documents (driver_id, document_type, storage_key, status)
VALUES ($1, $2, $2, 'pending') RETURNING id`, driverID, string(documentType)).Scan(&id); err != nil {
			t.Fatalf("seed %s: %v", documentType, err)
		}
		_, approved, err := repository.Review(t.Context(), id, driverID, domain.ReviewDecision{Status: domain.Approved})
		if err != nil {
			t.Fatalf("approve %s: %v", documentType, err)
		}
		isLast := index == len(required)-1
		if (approved != nil) != isLast {
			t.Fatalf("after %s approved driver = %+v, want one only after the last document", documentType, approved)
		}
		if isLast && (approved.Name != "Juan D. Cruz" || approved.Email != "lock-driver-9@example.test") {
			t.Fatalf("approved driver = %+v", approved)
		}
	}
}
