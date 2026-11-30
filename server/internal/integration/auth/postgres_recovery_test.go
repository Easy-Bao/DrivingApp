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
	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestCredentialChangesRevokeRefreshSessionsInPostgres(test *testing.T) {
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

	for _, kind := range []string{"password", "email"} {
		test.Run(kind, func(test *testing.T) {
			fixtureID := time.Now().UnixNano()
			account, err := users.Create(ctx, domain.User{
				Email:        fmt.Sprintf("recovery-%d@example.test", fixtureID),
				Phone:        fmt.Sprintf("+1555%07d", fixtureID%10_000_000),
				Name:         "Recovery test fixture",
				Role:         domain.Passenger,
				PasswordHash: "initial-fixture-hash",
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

			rotatedAt := time.Now().Add(-time.Minute)
			original := newRecoveryTestSession(test, account.ID, rotatedAt)
			active := newRecoveryTestSession(test, account.ID, rotatedAt)
			if err := sessions.Create(ctx, original); err != nil {
				test.Fatalf("create test session: %v", err)
			}
			if err := sessions.Rotate(ctx, original.TokenHash, active, rotatedAt); err != nil {
				test.Fatalf("rotate test session: %v", err)
			}

			newEmail := fmt.Sprintf("changed-%d@example.test", fixtureID)
			changeCredential := func(expected domain.User) error {
				if kind == "email" {
					return users.UpdateEmailAndRevokeSessions(ctx, expected, newEmail)
				}
				return users.UpdatePasswordAndRevokeSessions(ctx, expected, "replacement-fixture-hash")
			}
			stale := account
			stale.PasswordHash = "stale-fixture-hash"
			if err := changeCredential(stale); !errors.Is(err, domain.ErrEmailChangeStale) && !errors.Is(err, domain.ErrPasswordResetStale) {
				test.Fatalf("stale credential change: %v", err)
			}
			if _, err := sessions.FindActive(ctx, active.TokenHash, time.Now()); err != nil {
				test.Fatalf("stale change revoked a valid session: %v", err)
			}

			replacement := newRecoveryTestSession(test, account.ID, time.Now())
			rotationResult := make(chan error, 1)
			go func() {
				rotationResult <- sessions.Rotate(ctx, active.TokenHash, replacement, time.Now())
			}()
			changeErr := changeCredential(account)
			if err := <-rotationResult; err != nil && !errors.Is(err, domain.ErrInvalidRefreshToken) {
				test.Fatalf("concurrent refresh rotation: %v", err)
			}
			if changeErr != nil {
				test.Fatalf("change credential: %v", changeErr)
			}
			for _, revoked := range []domain.RefreshSession{original, active, replacement} {
				if _, err := sessions.FindActive(ctx, revoked.TokenHash, rotatedAt); !errors.Is(err, domain.ErrInvalidRefreshToken) {
					test.Fatalf("old refresh session survived credential change: %v", err)
				}
			}
			latest, err := users.FindByID(ctx, account.ID)
			if err != nil {
				test.Fatalf("load changed account: %v", err)
			}
			if (kind == "email" && latest.Email != newEmail) ||
				(kind == "password" && latest.PasswordHash != "replacement-fixture-hash") {
				test.Fatal("credential change was not persisted")
			}
		})
	}
}

func newRecoveryTestSession(test *testing.T, userID int, now time.Time) domain.RefreshSession {
	test.Helper()
	_, session, err := authapp.NewRefreshSession(userID, now)
	if err != nil {
		test.Fatalf("generate test session: %v", err)
	}
	return session
}
