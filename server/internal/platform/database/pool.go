package database

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

// PostgresNativePoolConfig controls native PostgreSQL pool limits and
// connection lifetimes.
type PostgresNativePoolConfig struct {
	MaxConnections int32
	MinConnections int32
	// MinIdleConnections keeps warm connections available without treating an
	// idle connection count as a hard upper bound.
	MinIdleConnections    int32
	ConnectionMaxLifetime time.Duration
	// ConnectionMaxLifetimeJitter spreads recycling so connections opened
	// together at startup are not all replaced at the same moment.
	ConnectionMaxLifetimeJitter time.Duration
	ConnectionMaxIdleTime       time.Duration
	PingTimeout                 time.Duration
}

const (
	// A stock PostgreSQL server allows 100 connections. Twenty per API
	// replica leaves room for several replicas, migrations and operators.
	_defaultMaxPoolConnections = 20
	_defaultMinPoolConnections = 4
)

// _defaultSessionParameters bound how long one connection can hold the
// database. A statement stops before the 15 second HTTP write deadline, a
// lock wait fails fast instead of queueing behind a stuck transaction, and a
// transaction left open without work is ended so its row locks are released.
// A value set in the database URL takes precedence.
var _defaultSessionParameters = map[string]string{
	"statement_timeout":                   "10000",
	"lock_timeout":                        "5000",
	"idle_in_transaction_session_timeout": "15000",
}

func DefaultPostgresNativePoolConfig() PostgresNativePoolConfig {
	return PostgresNativePoolConfig{
		MaxConnections:              _defaultMaxPoolConnections,
		MinConnections:              _defaultMinPoolConnections,
		MinIdleConnections:          _defaultMinPoolConnections,
		ConnectionMaxLifetime:       30 * time.Minute,
		ConnectionMaxLifetimeJitter: 5 * time.Minute,
		ConnectionMaxIdleTime:       5 * time.Minute,
		PingTimeout:                 5 * time.Second,
	}
}

func OpenPostgresPoolWithConfig(databaseURL string, config PostgresNativePoolConfig) (*pgxpool.Pool, error) {
	return OpenPostgresPoolWithContext(context.Background(), databaseURL, config)
}

// OpenPostgresPoolWithContext opens a native pool and verifies its first
// connection before returning ownership to the caller.
func OpenPostgresPoolWithContext(
	ctx context.Context,
	databaseURL string,
	config PostgresNativePoolConfig,
) (*pgxpool.Pool, error) {
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	if strings.TrimSpace(databaseURL) == "" {
		return nil, fmt.Errorf("database URL is required")
	}
	if err := config.Validate(); err != nil {
		return nil, err
	}

	poolConfig, err := pgxpool.ParseConfig(NormalizePostgresURL(strings.TrimSpace(databaseURL)))
	if err != nil {
		return nil, fmt.Errorf("parse postgresql pool configuration: %w", err)
	}
	poolConfig.MaxConns = config.MaxConnections
	poolConfig.MinConns = config.MinConnections
	poolConfig.MinIdleConns = config.MinIdleConnections
	poolConfig.MaxConnLifetime = config.ConnectionMaxLifetime
	// Jitter never exceeds half the lifetime, so a short configured lifetime
	// keeps working with the default jitter.
	poolConfig.MaxConnLifetimeJitter = min(
		config.ConnectionMaxLifetimeJitter,
		config.ConnectionMaxLifetime/2,
	)
	poolConfig.MaxConnIdleTime = config.ConnectionMaxIdleTime
	poolConfig.PingTimeout = config.PingTimeout
	if poolConfig.ConnConfig.ConnectTimeout == 0 {
		poolConfig.ConnConfig.ConnectTimeout = config.PingTimeout
	}
	if poolConfig.ConnConfig.RuntimeParams == nil {
		poolConfig.ConnConfig.RuntimeParams = make(map[string]string)
	}
	for name, value := range _defaultSessionParameters {
		if _, exists := poolConfig.ConnConfig.RuntimeParams[name]; !exists {
			poolConfig.ConnConfig.RuntimeParams[name] = value
		}
	}

	pool, err := pgxpool.NewWithConfig(ctx, poolConfig)
	if err != nil {
		return nil, fmt.Errorf("open postgresql pool: %w", err)
	}

	pingContext, cancel := context.WithTimeout(ctx, config.PingTimeout)
	defer cancel()
	if err := pool.Ping(pingContext); err != nil {
		pool.Close()
		return nil, fmt.Errorf("ping postgresql pool: %w", err)
	}

	return pool, nil
}

func (config PostgresNativePoolConfig) Validate() error {
	if config.MaxConnections <= 0 {
		return fmt.Errorf("postgresql max connections must be positive")
	}
	if config.MinConnections < 0 {
		return fmt.Errorf("postgresql min connections cannot be negative")
	}
	if config.MinConnections > config.MaxConnections {
		return fmt.Errorf("postgresql min connections cannot exceed max connections")
	}
	if config.MinIdleConnections < 0 {
		return fmt.Errorf("postgresql min idle connections cannot be negative")
	}
	if config.MinIdleConnections > config.MaxConnections {
		return fmt.Errorf("postgresql min idle connections cannot exceed max connections")
	}
	invalidConnectionLifetime := config.ConnectionMaxLifetime <= 0
	invalidIdleTime := config.ConnectionMaxIdleTime <= 0
	invalidPingTimeout := config.PingTimeout <= 0
	if invalidConnectionLifetime || invalidIdleTime || invalidPingTimeout {
		return fmt.Errorf("postgresql connection durations must be positive")
	}
	if config.ConnectionMaxLifetimeJitter < 0 {
		return fmt.Errorf("postgresql connection lifetime jitter cannot be negative")
	}
	return nil
}
