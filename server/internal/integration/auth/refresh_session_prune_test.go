//go:build integration

package auth_test

import (
	"context"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"testing"
	"time"

	authpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/adapter/postgres"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestPruneExpiredRemovesExpiredAndLongRevokedSessionsOnly(test *testing.T) {
	databaseURL := os.Getenv("TEST_DATABASE_URL")
	if databaseURL == "" {
		test.Skip("TEST_DATABASE_URL is not set")
	}
	config, err := pgxpool.ParseConfig(databaseURL)
	if err != nil {
		test.Fatal("invalid test database configuration")
	}
	host := config.ConnConfig.Host
	if !filepath.IsAbs(host) && host != "localhost" && !net.ParseIP(host).IsLoopback() {
		test.Skip("requires an isolated local test database")
	}
	ctx, cancel := context.WithTimeout(test.Context(), 10*time.Second)
	defer cancel()
	pool, err := pgxpool.NewWithConfig(ctx, config)
	if err != nil {
		test.Fatal("open test database pool")
	}
	defer pool.Close()
	users, err := authpostgres.NewUserRepository(pool)
	if err != nil {
		test.Fatalf("create user repository: %v", err)
	}
	sessions, err := authpostgres.NewRefreshSessionRepository(pool)
	if err != nil {
		test.Fatalf("create session repository: %v", err)
	}
	fixtureID := time.Now().UnixNano()
	account, err := users.Create(ctx, domain.User{
		Email:        fmt.Sprintf("prune-%d@example.test", fixtureID),
		Phone:        fmt.Sprintf("+1556%07d", fixtureID%10_000_000),
		Name:         "Prune test fixture",
		Role:         domain.Passenger,
		PasswordHash: "fixture-hash",
		IsVerified:   true,
	})
	if err != nil {
		test.Fatalf("create test account: %v", err)
	}
	test.Cleanup(func() {
		cleanupCtx, cancel := context.WithTimeout(context.Background(), time.Second)
		defer cancel()
		_, _ = pool.Exec(cleanupCtx, `DELETE FROM users WHERE id = $1`, account.ID)
	})

	now := time.Now().UTC()
	for _, session := range []struct {
		token     string
		expiresAt time.Time
		revokedAt *time.Time
	}{
		{"expired", now.Add(-time.Minute), nil},
		{"revoked-long-ago", now.Add(time.Hour), new(now.Add(-2 * time.Hour))},
		{"revoked-recently", now.Add(time.Hour), new(now.Add(-time.Minute))},
		{"active", now.Add(time.Hour), nil},
	} {
		if _, err := pool.Exec(ctx, `
INSERT INTO refresh_sessions (user_id, token_hash, expires_at, revoked_at)
VALUES ($1, $2, $3, $4)`, account.ID, fmt.Sprintf("%d-%s", fixtureID, session.token), session.expiresAt, session.revokedAt); err != nil {
			test.Fatalf("seed %s session: %v", session.token, err)
		}
	}

	if _, err := sessions.PruneExpired(ctx, now, now.Add(-time.Hour), 1); err != nil {
		test.Fatalf("prune sessions: %v", err)
	}
	rows, err := pool.Query(ctx, `SELECT token_hash FROM refresh_sessions WHERE user_id = $1 ORDER BY token_hash`, account.ID)
	if err != nil {
		test.Fatalf("read remaining sessions: %v", err)
	}
	defer rows.Close()
	var remaining []string
	for rows.Next() {
		var token string
		if err := rows.Scan(&token); err != nil {
			test.Fatal(err)
		}
		remaining = append(remaining, token)
	}
	want := []string{fmt.Sprintf("%d-active", fixtureID), fmt.Sprintf("%d-revoked-recently", fixtureID)}
	if fmt.Sprint(remaining) != fmt.Sprint(want) {
		test.Fatalf("remaining sessions = %v, want %v", remaining, want)
	}
}
