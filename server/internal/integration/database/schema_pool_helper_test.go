//go:build integration

package database_test

import (
	"context"
	"os"
	"testing"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

func openIsolatedSchemaPool(t *testing.T, ctx context.Context, prefix string, schemaFiles ...string) *pgxpool.Pool {
	t.Helper()
	conn := openIsolatedSchemaConn(t, ctx, prefix)
	var schemaName string
	if err := conn.QueryRow(ctx, "SELECT current_schema()").Scan(&schemaName); err != nil {
		t.Fatalf("read isolated schema name: %v", err)
	}
	createSchemaTables(t, ctx, conn, schemaFiles...)
	config, err := pgxpool.ParseConfig(requireIntegrationDatabaseURL(t))
	if err != nil {
		t.Fatalf("parse test PostgreSQL pool config: %v", err)
	}
	config.ConnConfig.RuntimeParams["search_path"] = schemaName
	pool, err := pgxpool.NewWithConfig(ctx, config)
	if err != nil {
		t.Fatalf("open isolated schema pool: %v", err)
	}
	// Close the pool before openIsolatedSchemaConn drops the schema.
	t.Cleanup(pool.Close)
	return pool
}

func createSchemaTables(t *testing.T, ctx context.Context, conn *pgx.Conn, schemaFiles ...string) {
	t.Helper()
	for _, name := range schemaFiles {
		ddl, err := os.ReadFile("../../../db/schema/" + name + ".sql")
		if err != nil {
			t.Fatalf("read %s schema: %v", name, err)
		}
		if _, err := conn.Exec(ctx, string(ddl)); err != nil {
			t.Fatalf("create %s: %v", name, err)
		}
	}
}
