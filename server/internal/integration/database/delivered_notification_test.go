//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

func TestDeliveredNotificationIsListedButNotPushedAgain(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	pool := openIsolatedSchemaPool(t, ctx, "delivered_notification", "users", "notifications")
	var passengerID int
	if err := pool.QueryRow(ctx, `
INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ('Inbox Passenger', '+639170000951', 'inbox@example.test', 'hash', 'passenger', true)
RETURNING id`).Scan(&passengerID); err != nil {
		t.Fatalf("create passenger: %v", err)
	}
	store, err := postgres.NewStore(pool)
	if err != nil {
		t.Fatal(err)
	}
	if err := store.SaveDelivered(ctx, domain.InboxNotification{
		UserID: passengerID, Type: "ride", Title: "Driver arrived", Body: "Your driver is waiting at the pickup.",
	}); err != nil {
		t.Fatalf("SaveDelivered() error = %v", err)
	}
	var unread int
	if err := pool.QueryRow(ctx, `
SELECT count(*) FROM notifications
WHERE user_id = $1 AND type = 'ride' AND title = 'Driver arrived' AND NOT is_read`, passengerID).Scan(&unread); err != nil {
		t.Fatal(err)
	}
	pending, err := store.ClaimUnpushedNotifications(ctx, 10)
	if err != nil || unread != 1 || len(pending) != 0 {
		t.Fatalf("unread = %d, pending = %+v, %v", unread, pending, err)
	}
}
