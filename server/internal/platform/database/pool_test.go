package database

import (
	"context"
	"testing"
	"time"
)

func TestOpenPostgresPoolWithContextStopsBeforeOpeningWhenCanceled(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	cancel()

	_, err := OpenPostgresPoolWithContext(
		ctx,
		"postgres://localhost/test",
		DefaultPostgresNativePoolConfig(),
	)
	if err != context.Canceled {
		t.Fatalf("error = %v, want context canceled", err)
	}
}

func TestDefaultPostgresNativePoolConfigRecyclesConnectionsWithinThirtyMinutes(t *testing.T) {
	config := DefaultPostgresNativePoolConfig()

	if config.ConnectionMaxLifetime != 30*time.Minute {
		t.Fatalf("connection max lifetime = %s, want 30m", config.ConnectionMaxLifetime)
	}
}

func TestDefaultPostgresNativePoolConfigPrunesStaleIdleConnections(t *testing.T) {
	config := DefaultPostgresNativePoolConfig()

	if config.ConnectionMaxIdleTime != 5*time.Minute {
		t.Fatalf("connection max idle time = %s, want 5m", config.ConnectionMaxIdleTime)
	}
}

func TestOpenPostgresPoolRejectsInvalidConfigBeforeConnecting(t *testing.T) {
	config := DefaultPostgresNativePoolConfig()
	config.MinIdleConnections = config.MaxConnections + 1

	_, err := OpenPostgresPoolWithConfig("postgres://localhost/test", config)
	if err == nil {
		t.Fatal("expected invalid pool configuration to fail")
	}
}

func TestDefaultPostgresNativePoolConfigFitsSeveralReplicas(t *testing.T) {
	config := DefaultPostgresNativePoolConfig()

	// A stock PostgreSQL server allows 100 connections; four replicas must
	// fit with room left for migrations and operators.
	if config.MaxConnections > 25 {
		t.Fatalf("max connections = %d, want at most 25", config.MaxConnections)
	}
	if config.MinConnections != 4 || config.MinIdleConnections != 4 {
		t.Fatalf(
			"min connections = %d, min idle = %d, want 4 and 4",
			config.MinConnections,
			config.MinIdleConnections,
		)
	}
	if config.ConnectionMaxLifetimeJitter <= 0 {
		t.Fatalf("connection lifetime jitter = %s, want positive", config.ConnectionMaxLifetimeJitter)
	}
}

func TestDefaultSessionParametersBoundStatementsLocksAndIdleTransactions(t *testing.T) {
	want := map[string]string{
		"statement_timeout":                   "10000",
		"lock_timeout":                        "5000",
		"idle_in_transaction_session_timeout": "15000",
	}
	for name, value := range want {
		if got := _defaultSessionParameters[name]; got != value {
			t.Fatalf("%s = %q, want %q", name, got, value)
		}
	}
}

func TestPostgresNativePoolConfigRejectsNegativeJitter(t *testing.T) {
	config := DefaultPostgresNativePoolConfig()
	config.ConnectionMaxLifetimeJitter = -time.Second

	if err := config.Validate(); err == nil {
		t.Fatal("expected negative jitter to fail validation")
	}
}

func TestDefaultPostgresNativePoolConfigIgnoresEnv(t *testing.T) {
	t.Setenv("DATABASE_MAX_CONNS", "120")
	t.Setenv("DATABASE_MIN_IDLE_CONNS", "20")

	config := DefaultPostgresNativePoolConfig()

	if config.MaxConnections == 120 {
		t.Fatalf("max connections should not read DATABASE_MAX_CONNS")
	}
	if config.MinIdleConnections == 20 {
		t.Fatalf("min idle connections should not read DATABASE_MIN_IDLE_CONNS")
	}
}
