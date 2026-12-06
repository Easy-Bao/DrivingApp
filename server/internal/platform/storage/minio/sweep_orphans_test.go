//go:build integration

package minio

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"

	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgxpool"
	miniosdk "github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
)

func TestSweepOrphansRemovesOnlyOldUnreferencedObjects(t *testing.T) {
	databaseURL := os.Getenv("TEST_DATABASE_URL")
	if databaseURL == "" {
		t.Skip("TEST_DATABASE_URL is not set")
	}
	config, err := pgxpool.ParseConfig(databaseURL)
	if err != nil {
		t.Fatal("invalid test database configuration")
	}
	host := config.ConnConfig.Host
	if !filepath.IsAbs(host) && host != "localhost" && !net.ParseIP(host).IsLoopback() {
		t.Skip("requires an isolated local test database")
	}
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Second)
	defer cancel()
	pool, err := pgxpool.NewWithConfig(ctx, config)
	if err != nil {
		t.Fatal("open test database pool")
	}
	defer pool.Close()

	var mu sync.Mutex
	deleted := map[string]bool{}
	failKey := ""
	server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		if request.Method != http.MethodDelete {
			writer.WriteHeader(http.StatusMethodNotAllowed)
			return
		}
		key := strings.TrimPrefix(request.URL.Path, "/private/")
		mu.Lock()
		defer mu.Unlock()
		if key == failKey {
			writer.WriteHeader(http.StatusServiceUnavailable)
			return
		}
		deleted[key] = true
		writer.WriteHeader(http.StatusNoContent)
	}))
	t.Cleanup(server.Close)
	client, err := miniosdk.New(strings.TrimPrefix(server.URL, "http://"), &miniosdk.Options{
		Creds:      credentials.NewStaticV4("access", "secret", ""),
		Region:     "us-east-1",
		MaxRetries: 1,
	})
	if err != nil {
		t.Fatal(err)
	}
	store := &ObjectStore{client: client, pool: pool, queries: databasepostgres.New(pool), config: Config{Bucket: "private"}}

	fixture := time.Now().UnixNano()
	key := func(name string) string {
		sum := sha256.Sum256(fmt.Appendf(nil, "%d-%s", fixture, name))
		return _minioObjectKeyPrefix + hex.EncodeToString(sum[:])
	}
	objects := map[string]time.Duration{
		"old-orphan":   48 * time.Hour,
		"young-orphan": time.Hour,
		"chat-picture": 48 * time.Hour,
		"avatar":       48 * time.Hour,
		"undeletable":  48 * time.Hour,
	}
	for name, age := range objects {
		if _, err := pool.Exec(ctx, `
INSERT INTO private_objects (storage_key, external_storage_key, content_type, size_bytes, checksum_sha256, created_at)
VALUES ($1, $2, 'image/png', 1, repeat('a', 64), now() - $3::interval)`,
			key(name), key(name+"-external"), fmt.Sprintf("%d seconds", int(age.Seconds()))); err != nil {
			t.Fatalf("seed %s: %v", name, err)
		}
	}
	roomID := fmt.Sprintf("sweep-room-%d", fixture)
	var userID int
	if err := pool.QueryRow(ctx, `
INSERT INTO users (phone, email, password_hash, role)
VALUES ($1, $2, 'fixture-hash', 'passenger')
RETURNING id`, fmt.Sprintf("+1557%07d", fixture%10_000_000), fmt.Sprintf("sweep-%d@example.test", fixture)).Scan(&userID); err != nil {
		t.Fatalf("seed user: %v", err)
	}
	if _, err := pool.Exec(ctx, `
INSERT INTO passenger_profiles (user_id, name, avatar_storage_key) VALUES ($1, 'Sweep fixture', $2);
`, userID, key("avatar")); err != nil {
		t.Fatalf("seed avatar: %v", err)
	}
	if _, err := pool.Exec(ctx, `INSERT INTO chat_rooms (room_id, passenger_id, driver_id) VALUES ($1, '1', '2')`, roomID); err != nil {
		t.Fatalf("seed chat room: %v", err)
	}
	if _, err := pool.Exec(ctx, `
INSERT INTO chat_messages (id, room_id, sender_id, image_key) VALUES ($1, $2, '1', $3)`,
		roomID+"-message", roomID, key("chat-picture")); err != nil {
		t.Fatalf("seed chat picture: %v", err)
	}
	t.Cleanup(func() {
		cleanupCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		_, _ = pool.Exec(cleanupCtx, `DELETE FROM chat_rooms WHERE room_id = $1`, roomID)
		_, _ = pool.Exec(cleanupCtx, `DELETE FROM passenger_profiles WHERE user_id = $1`, userID)
		_, _ = pool.Exec(cleanupCtx, `DELETE FROM users WHERE id = $1`, userID)
		for name := range objects {
			_, _ = pool.Exec(cleanupCtx, `DELETE FROM private_objects WHERE storage_key = $1`, key(name))
		}
	})
	failKey = key("undeletable-external")

	if _, err := store.SweepOrphans(ctx); err == nil {
		t.Fatal("SweepOrphans() hid the failed object delete")
	}
	remaining := map[string]bool{}
	for name := range objects {
		var exists bool
		if err := pool.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM private_objects WHERE storage_key = $1)`, key(name)).Scan(&exists); err != nil {
			t.Fatal(err)
		}
		remaining[name] = exists
	}
	want := map[string]bool{"old-orphan": false, "young-orphan": true, "chat-picture": true, "avatar": true, "undeletable": true}
	for name, exists := range want {
		if remaining[name] != exists {
			t.Errorf("%s metadata kept = %v, want %v", name, remaining[name], exists)
		}
	}
	mu.Lock()
	defer mu.Unlock()
	if !deleted[key("old-orphan-external")] {
		t.Error("the old orphan was not removed from the object store")
	}
	for _, name := range []string{"young-orphan", "chat-picture", "avatar"} {
		if deleted[key(name+"-external")] {
			t.Errorf("%s was removed from the object store", name)
		}
	}
}
