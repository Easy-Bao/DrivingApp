package database

import (
	"context"
	"strings"
	"testing"
	"time"
)

func TestOpenPostgresMigrationDatabaseWithContextStopsBeforeOpeningWhenCanceled(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	cancel()

	_, err := OpenPostgresMigrationDatabaseWithContext(
		ctx,
		"postgres://localhost/test",
		time.Second,
	)
	if err != context.Canceled {
		t.Fatalf("error = %v, want context canceled", err)
	}
}

func TestOpenPostgresMigrationDatabaseRejectsInvalidInputBeforeConnecting(t *testing.T) {
	tests := []struct {
		name         string
		databaseURL  string
		pingTimeout  time.Duration
		wantContains string
	}{
		{
			name:         "missing URL",
			pingTimeout:  time.Second,
			wantContains: "database URL is required",
		},
		{
			name:         "missing timeout",
			databaseURL:  "postgres://localhost/test",
			wantContains: "ping timeout must be positive",
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			_, err := OpenPostgresMigrationDatabaseWithContext(
				context.Background(),
				test.databaseURL,
				test.pingTimeout,
			)
			if err == nil || !strings.Contains(err.Error(), test.wantContains) {
				t.Fatalf("error = %v, want %q", err, test.wantContains)
			}
		})
	}
}

func TestMigrationConnectionsBoundLockWaits(t *testing.T) {
	config, err := migrationConnectionConfig("postgres://user@db.example:5432/driveapp")
	if err != nil {
		t.Fatal(err)
	}
	if got := config.RuntimeParams["lock_timeout"]; got != _defaultMigrationLockTimeout {
		t.Fatalf("lock_timeout = %q, want %q", got, _defaultMigrationLockTimeout)
	}
	config, err = migrationConnectionConfig("postgres://user@db.example:5432/driveapp?lock_timeout=30s")
	if err != nil {
		t.Fatal(err)
	}
	if got := config.RuntimeParams["lock_timeout"]; got != "30s" {
		t.Fatalf("configured lock_timeout = %q, want 30s", got)
	}
}
