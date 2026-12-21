//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	adminpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

func TestAddingAnAdminWithAReusedRequestIDIsRefused(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "admin_account_audit", "users", "audit_events")
	var actorID int
	if err := pool.QueryRow(ctx, `INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ('Ops', '+639170000001', 'ops@example.test', 'x', 'admin', true) RETURNING id`).Scan(&actorID); err != nil {
		t.Fatal(err)
	}
	reader, err := adminpostgres.NewStatsReader(pool)
	if err != nil {
		t.Fatal(err)
	}
	newSetup := func(email, phone string) domain.AdminSetup {
		setup, err := domain.NewAdminSetup(email, "New Admin", phone, "long-enough-password")
		if err != nil {
			t.Fatal(err)
		}
		return setup
	}

	if _, err := reader.CreateAdmin(ctx, actorID, newSetup("first@example.test", "+639170000002"), "hash", "reused-request"); err != nil {
		t.Fatalf("first CreateAdmin() error = %v", err)
	}
	if _, err := reader.CreateAdmin(ctx, actorID, newSetup("second@example.test", "+639170000003"), "hash", "reused-request"); err == nil {
		t.Fatal("second CreateAdmin() with the same request id succeeded, want an error")
	}

	var admins, audits int
	if err := pool.QueryRow(ctx, `SELECT (SELECT count(*) FROM users WHERE role = 'admin'), (SELECT count(*) FROM audit_events)`).Scan(&admins, &audits); err != nil {
		t.Fatal(err)
	}
	if admins != 2 || audits != 1 {
		t.Fatalf("admins = %d, audit rows = %d; want 2 and 1, every new admin audited", admins, audits)
	}
}
