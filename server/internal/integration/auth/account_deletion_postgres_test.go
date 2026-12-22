//go:build integration

package auth_test

import (
	"context"
	"errors"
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

func TestDeleteAccountClearsDetailsAndFreesTheEmailInPostgres(test *testing.T) {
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
	// Cleanups run in reverse order, so account cleanup can still use the pool.
	test.Cleanup(pool.Close)
	users, err := authpostgres.NewUserRepository(pool)
	if err != nil {
		test.Fatalf("create user repository: %v", err)
	}

	fixtureID := time.Now().UnixNano()
	email := fmt.Sprintf("deletion-%d@example.test", fixtureID)
	account, err := users.Create(ctx, domain.User{
		Email:        email,
		Phone:        fmt.Sprintf("+1556%07d", fixtureID%10_000_000),
		Name:         "Deletion test fixture",
		Role:         domain.Passenger,
		PasswordHash: "deletion-fixture-hash",
		IsVerified:   true,
	})
	if err != nil {
		test.Fatalf("create test account: %v", err)
	}
	test.Cleanup(func() {
		cleanupCtx, cancel := context.WithTimeout(context.Background(), time.Second)
		defer cancel()
		if _, err := pool.Exec(cleanupCtx, `DELETE FROM users WHERE id = $1`, account.ID); err != nil {
			test.Errorf("delete test account: %v", err)
		}
	})

	stale := account
	stale.PasswordHash = "stale-fixture-hash"
	if _, err := users.DeleteAccount(ctx, stale); !errors.Is(err, domain.ErrPasswordResetStale) {
		test.Fatalf("DeleteAccount(stale) error = %v, want ErrPasswordResetStale", err)
	}

	if _, err := users.DeleteAccount(ctx, account); err != nil {
		test.Fatalf("DeleteAccount() error = %v", err)
	}
	var status, storedEmail, name string
	if err := pool.QueryRow(ctx, `SELECT account_status, email, COALESCE(name, '') FROM users WHERE id = $1`, account.ID).
		Scan(&status, &storedEmail, &name); err != nil {
		test.Fatalf("read deleted account: %v", err)
	}
	if status != "deleted" || storedEmail == email || name != "" {
		test.Fatalf("deleted account = %q, %q, %q; want cleared", status, storedEmail, name)
	}
	if _, err := users.FindByEmail(ctx, email); !errors.Is(err, domain.ErrUserNotFound) {
		test.Fatalf("FindByEmail(original) error = %v, want ErrUserNotFound", err)
	}
	if _, err := users.DeleteAccount(ctx, account); !errors.Is(err, domain.ErrPasswordResetStale) {
		test.Fatalf("second DeleteAccount() error = %v, want ErrPasswordResetStale", err)
	}
}
