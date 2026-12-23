//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

func TestReopenAndExpiryRemindersFollowTheLatestUpload(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "driver_document_review_details_it")
	if _, err := connection.Exec(ctx, `
CREATE TABLE driver_documents (
    id integer PRIMARY KEY,
    driver_id integer NOT NULL,
    document_type text NOT NULL,
    storage_key text NOT NULL DEFAULT 'key',
    status text NOT NULL,
    content_type text NOT NULL DEFAULT 'image/png',
    size_bytes bigint NOT NULL DEFAULT 0,
    checksum_sha256 text NOT NULL DEFAULT '',
    created_at timestamptz NOT NULL,
    reviewed_at timestamptz,
    reviewed_by integer,
    rejection_reason text NOT NULL DEFAULT '',
    expires_on date,
    expiry_reminder_sent_at timestamptz
);
INSERT INTO driver_documents
    (id, driver_id, document_type, status, created_at, reviewed_at, reviewed_by, rejection_reason, expires_on, expiry_reminder_sent_at)
VALUES
    (1, 1, 'driver_license', 'rejected', '2026-12-01', '2026-12-02', 9, 'Blurry', NULL, NULL),
    (2, 1, 'vehicle_registration', 'rejected', '2026-12-01', '2026-12-02', 9, 'Old', NULL, NULL),
    (3, 1, 'vehicle_registration', 'pending', '2026-12-03', NULL, NULL, '', NULL, NULL),
    (4, 2, 'driver_license', 'approved', '2026-11-01', '2026-11-02', 9, '', '2026-12-20', NULL),
    (5, 3, 'driver_license', 'approved', '2026-11-01', '2026-11-02', 9, '', '2026-12-20', '2026-12-14'),
    (6, 4, 'driver_license', 'approved', '2026-11-01', '2026-11-02', 9, '', '2027-06-01', NULL),
    (7, 5, 'driver_license', 'approved', '2026-11-01', '2026-11-02', 9, '', '2026-12-10', '2026-12-01'),
    (8, 6, 'driver_license', 'approved', '2026-10-01', '2026-10-02', 9, '', '2026-12-18', NULL),
    (9, 6, 'driver_license', 'pending', '2026-12-10', NULL, NULL, '', NULL, NULL);`); err != nil {
		t.Fatalf("create driver document schema: %v", err)
	}
	queries := databasepostgres.New(connection)

	reopened, err := queries.ReopenRejectedDriverDocument(ctx, 1)
	if err != nil {
		t.Fatalf("reopen latest rejected: %v", err)
	}
	if reopened.Status != "pending" || reopened.ReviewedAt.Valid || reopened.ReviewedBy.Valid || reopened.RejectionReason != "" {
		t.Fatalf("reopened = %+v", reopened)
	}
	if _, err := queries.ReopenRejectedDriverDocument(ctx, 2); err != pgx.ErrNoRows {
		t.Fatalf("reopening a replaced upload err = %v", err)
	}

	now := time.Date(2026, 12, 15, 4, 0, 0, 0, time.UTC)
	upcoming, err := connection.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	soon, err := queries.WithTx(upcoming).MarkDueDriverDocumentExpiryReminders(ctx, databasepostgres.MarkDueDriverDocumentExpiryRemindersParams{
		SentAt:       pgtype.Timestamptz{Time: now, Valid: true},
		ExpiresFrom:  pgtype.Date{Time: now, Valid: true},
		DueBy:        pgtype.Date{Time: now.Add(14 * 24 * time.Hour), Valid: true},
		RemindBefore: pgtype.Timestamptz{Time: now.Add(-7 * 24 * time.Hour), Valid: true},
	})
	if err != nil || len(soon) != 1 || soon[0].ID != 4 {
		t.Fatalf("upcoming reminders = %+v, %v, want document 4 only", soon, err)
	}
	if err := upcoming.Rollback(ctx); err != nil {
		t.Fatal(err)
	}
	reminded, err := queries.MarkDueDriverDocumentExpiryReminders(ctx, databasepostgres.MarkDueDriverDocumentExpiryRemindersParams{
		SentAt:       pgtype.Timestamptz{Time: now, Valid: true},
		ExpiresFrom:  pgtype.Date{Time: time.Time{}, Valid: true},
		DueBy:        pgtype.Date{Time: now.Add(14 * 24 * time.Hour), Valid: true},
		RemindBefore: pgtype.Timestamptz{Time: now.Add(-7 * 24 * time.Hour), Valid: true},
	})
	if err != nil {
		t.Fatalf("mark due reminders: %v", err)
	}
	got := map[int32]bool{}
	for _, document := range reminded {
		got[document.ID] = true
		if !document.ExpiryReminderSentAt.Valid || !document.ExpiryReminderSentAt.Time.Equal(now) {
			t.Fatalf("document %d reminder time = %+v", document.ID, document.ExpiryReminderSentAt)
		}
	}
	if len(got) != 2 || !got[4] || !got[7] {
		t.Fatalf("reminded = %v, want documents 4 and 7 only", got)
	}

	single, err := queries.MarkDriverDocumentExpiryReminded(ctx, databasepostgres.MarkDriverDocumentExpiryRemindedParams{
		ID:     6,
		SentAt: pgtype.Timestamptz{Time: now, Valid: true},
	})
	if err != nil || single.ID != 6 {
		t.Fatalf("single reminder = %+v, %v", single, err)
	}
	if _, err := queries.MarkDriverDocumentExpiryReminded(ctx, databasepostgres.MarkDriverDocumentExpiryRemindedParams{
		ID:     3,
		SentAt: pgtype.Timestamptz{Time: now, Valid: true},
	}); err != pgx.ErrNoRows {
		t.Fatalf("reminding a pending upload err = %v", err)
	}
}
