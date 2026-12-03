//go:build integration

package database_test

import (
	"context"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func TestRefreshSessionFamiliesKeepOneLiveSessionAndRevokeTogether(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	connection := openIsolatedSchemaConn(t, ctx, "refresh_family_it")
	if _, err := connection.Exec(ctx, `
CREATE TABLE refresh_sessions (
    id serial PRIMARY KEY,
    user_id integer NOT NULL,
    token_hash varchar(64) NOT NULL UNIQUE,
    expires_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_used_at timestamptz,
    revoked_at timestamptz,
    rotation_grace_until timestamptz,
    family_id uuid NOT NULL DEFAULT gen_random_uuid()
);`); err != nil {
		t.Fatalf("create refresh session schema: %v", err)
	}

	queries := databasepostgres.New(connection)
	now := time.Now().UTC()
	expires := pgutil.ToTimestamptz(now.Add(24 * time.Hour))
	if err := queries.CreateRefreshSession(ctx, databasepostgres.CreateRefreshSessionParams{
		UserID: 1, TokenHash: "root", ExpiresAt: expires,
	}); err != nil {
		t.Fatalf("create root session: %v", err)
	}
	if err := queries.CreateRefreshSession(ctx, databasepostgres.CreateRefreshSessionParams{
		UserID: 1, TokenHash: "other-device", ExpiresAt: expires,
	}); err != nil {
		t.Fatalf("create unrelated session: %v", err)
	}

	rotate := func(from, to string) {
		t.Helper()
		current, err := queries.GetActiveRefreshSessionForUpdate(ctx, databasepostgres.GetActiveRefreshSessionForUpdateParams{
			TokenHash: from,
			Now:       pgutil.ToTimestamptz(now),
		})
		if err != nil {
			t.Fatalf("load %s: %v", from, err)
		}
		if err := queries.RevokeOtherRefreshSessionsInFamily(ctx, databasepostgres.RevokeOtherRefreshSessionsInFamilyParams{
			FamilyID: current.FamilyID, KeepID: current.ID, Now: pgutil.ToTimestamptz(now),
		}); err != nil {
			t.Fatalf("revoke siblings of %s: %v", from, err)
		}
		if _, err := queries.RevokeRefreshSessionByID(ctx, databasepostgres.RevokeRefreshSessionByIDParams{
			ID: current.ID, RevokedAt: pgutil.ToTimestamptz(now),
		}); err != nil {
			t.Fatalf("revoke %s: %v", from, err)
		}
		if err := queries.CreateRotatedRefreshSession(ctx, databasepostgres.CreateRotatedRefreshSessionParams{
			UserID: 1, TokenHash: to, ExpiresAt: expires, FamilyID: current.FamilyID,
		}); err != nil {
			t.Fatalf("create %s: %v", to, err)
		}
	}

	rotate("root", "first")
	rotate("root", "retry")

	var live int
	if err := connection.QueryRow(ctx, `
SELECT count(*) FROM refresh_sessions
WHERE revoked_at IS NULL AND token_hash <> 'other-device'`).Scan(&live); err != nil {
		t.Fatalf("count live sessions: %v", err)
	}
	if live != 1 {
		t.Fatalf("live sessions after a grace retry = %d, want 1", live)
	}

	rows, err := queries.RevokeRefreshSessionFamilyByTokenHash(ctx, databasepostgres.RevokeRefreshSessionFamilyByTokenHashParams{
		TokenHash: "root",
		Now:       pgutil.ToTimestamptz(now),
	})
	if err != nil {
		t.Fatalf("revoke family: %v", err)
	}
	if rows != 3 {
		t.Fatalf("revoked family rows = %d, want 3", rows)
	}
	var remaining int
	if err := connection.QueryRow(ctx, `
SELECT count(*) FROM refresh_sessions
WHERE revoked_at IS NULL OR rotation_grace_until IS NOT NULL`).Scan(&remaining); err != nil {
		t.Fatalf("count usable sessions: %v", err)
	}
	if remaining != 1 {
		t.Fatalf("usable sessions after family revocation = %d, want only the other device", remaining)
	}
}
