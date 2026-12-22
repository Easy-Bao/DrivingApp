//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	adminpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

func TestSendingAnAnnouncementWithAReusedRequestIDIsRefused(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "announcement_audit", "users", "notifications", "announcements", "audit_events")
	var adminID int
	if err := pool.QueryRow(ctx, `INSERT INTO users (name, phone, email, password_hash, role, is_verified) VALUES
('Ops', '+639170000001', 'ops@example.test', 'x', 'admin', true),
('Driver', '+639170000002', 'driver@example.test', 'x', 'driver', true) RETURNING id`).Scan(&adminID); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	send := func(title string) error {
		draft, err := domain.NewAnnouncementDraft("drivers", title, "Body")
		if err != nil {
			t.Fatal(err)
		}
		_, err = reader.SendAnnouncement(ctx, adminID, draft, "reused-request")
		return err
	}

	if err := send("First"); err != nil {
		t.Fatalf("first send error = %v", err)
	}
	if err := send("Second"); err == nil {
		t.Fatal("second send with the same request id succeeded, want an error")
	}

	var notifications, announcements, audits int
	if err := pool.QueryRow(ctx, `SELECT (SELECT count(*) FROM notifications), (SELECT count(*) FROM announcements), (SELECT count(*) FROM audit_events)`).Scan(&notifications, &announcements, &audits); err != nil {
		t.Fatal(err)
	}
	if notifications != 1 || announcements != 1 || audits != 1 {
		t.Fatalf("notifications = %d, announcements = %d, audit rows = %d; want 1 each", notifications, announcements, audits)
	}
}
