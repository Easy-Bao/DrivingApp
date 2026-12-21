//go:build integration

package database_test

import (
	"context"
	"os"
	"testing"
	"time"

	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

func TestAnnouncementsReachOnlyActiveAccountsInTheAudience(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "announcements_it")
	usersTable, err := os.ReadFile("../../../db/schema/users.sql")
	if err != nil {
		t.Fatalf("read users schema: %v", err)
	}
	announcementsTable, err := os.ReadFile("../../../db/schema/announcements.sql")
	if err != nil {
		t.Fatalf("read announcements schema: %v", err)
	}
	if _, err := connection.Exec(ctx, string(usersTable)+`
CREATE TABLE notifications (
    id serial PRIMARY KEY,
    user_id integer NOT NULL REFERENCES users (id),
    type text NOT NULL DEFAULT 'general',
    title text NOT NULL,
    body text NOT NULL,
    is_read boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    pushed_at timestamptz
);
INSERT INTO users (id, name, phone, email, password_hash, role, account_status) VALUES
    (1, 'Ops Admin', '+639170000001', 'ops@example.test', 'h', 'admin', 'active'),
    (2, 'Driver A', '+639170000002', 'a@example.test', 'h', 'driver', 'active'),
    (3, 'Driver B', '+639170000003', 'b@example.test', 'h', 'driver', 'suspended'),
    (4, 'Rider A', '+639170000004', 'c@example.test', 'h', 'passenger', 'active'),
    (5, 'Rider B', '+639170000005', 'd@example.test', 'h', 'passenger', 'deleted');`+string(announcementsTable)); err != nil {
		t.Fatalf("create announcement schema: %v", err)
	}
	queries := databasepostgres.New(connection)

	queued, err := queries.QueueAnnouncementNotifications(ctx, databasepostgres.QueueAnnouncementNotificationsParams{
		Title: "Pilot starts Monday",
		Body:  "Please update the app.",
		Roles: []string{"driver", "passenger"},
	})
	if err != nil {
		t.Fatalf("queue announcement notifications: %v", err)
	}
	if queued != 2 {
		t.Fatalf("queued = %d, want 2 (active driver and rider only, never admins or inactive accounts)", queued)
	}
	var recipients []int32
	rows, err := connection.Query(ctx, `SELECT user_id FROM notifications WHERE type = 'announcement' AND pushed_at IS NULL ORDER BY user_id`)
	if err != nil {
		t.Fatal(err)
	}
	for rows.Next() {
		var id int32
		if err := rows.Scan(&id); err != nil {
			t.Fatal(err)
		}
		recipients = append(recipients, id)
	}
	if rows.Err() != nil || len(recipients) != 2 || recipients[0] != 2 || recipients[1] != 4 {
		t.Fatalf("recipients = %v, err = %v; want [2 4] waiting for the push relay", recipients, rows.Err())
	}

	onlyDrivers, err := queries.QueueAnnouncementNotifications(ctx, databasepostgres.QueueAnnouncementNotificationsParams{
		Title: "Drivers", Body: "Top up before Monday.", Roles: []string{"driver"},
	})
	if err != nil || onlyDrivers != 1 {
		t.Fatalf("drivers only = %d, %v; want 1", onlyDrivers, err)
	}

	created, err := queries.CreateAnnouncement(ctx, databasepostgres.CreateAnnouncementParams{
		Audience: "everyone", Title: "Pilot starts Monday", Body: "Please update the app.",
		RecipientCount: int32(queued), SentBy: pgtype.Int4{Int32: 1, Valid: true},
	})
	if err != nil {
		t.Fatalf("create announcement: %v", err)
	}
	if _, err := queries.CreateAnnouncement(ctx, databasepostgres.CreateAnnouncementParams{
		Audience: "admins", Title: "x", Body: "y", RecipientCount: 1,
	}); err == nil {
		t.Fatal("an unknown audience must be rejected by the table")
	}

	listed, err := queries.ListAnnouncements(ctx, 10)
	if err != nil {
		t.Fatalf("list announcements: %v", err)
	}
	if len(listed) != 1 || listed[0].ID != created.ID || listed[0].SentByName != "Ops Admin" || listed[0].RecipientCount != 2 {
		t.Fatalf("listed = %+v", listed)
	}
}
