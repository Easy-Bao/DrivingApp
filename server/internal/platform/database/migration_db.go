package database

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/stdlib"
)

// A migration waiting on a busy table holds its place in the lock queue and
// blocks every request behind it. Failing after a few seconds lets the deploy
// be retried at a quieter moment instead; append lock_timeout to the database
// URL to choose another limit.
const _defaultMigrationLockTimeout = "5s"

func OpenPostgresMigrationDatabase(databaseURL string) (*sql.DB, error) {
	return OpenPostgresMigrationDatabaseWithContext(
		context.Background(),
		databaseURL,
		DefaultPostgresNativePoolConfig().PingTimeout,
	)
}

func OpenPostgresMigrationDatabaseWithContext(
	ctx context.Context,
	databaseURL string,
	pingTimeout time.Duration,
) (*sql.DB, error) {
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	if strings.TrimSpace(databaseURL) == "" {
		return nil, fmt.Errorf("database URL is required")
	}
	if pingTimeout <= 0 {
		return nil, fmt.Errorf("postgresql migration ping timeout must be positive")
	}

	connectionConfig, err := migrationConnectionConfig(databaseURL)
	if err != nil {
		return nil, err
	}
	sqlDatabase := stdlib.OpenDB(*connectionConfig)
	sqlDatabase.SetMaxOpenConns(1)
	sqlDatabase.SetMaxIdleConns(1)

	pingContext, cancel := context.WithTimeout(ctx, pingTimeout)
	defer cancel()
	if err := sqlDatabase.PingContext(pingContext); err != nil {
		pingErr := fmt.Errorf("ping postgresql migration database: %w", err)
		if closeErr := sqlDatabase.Close(); closeErr != nil {
			return nil, errors.Join(
				pingErr,
				fmt.Errorf("close postgresql migration database after failed ping: %w", closeErr),
			)
		}
		return nil, pingErr
	}

	return sqlDatabase, nil
}

func migrationConnectionConfig(databaseURL string) (*pgx.ConnConfig, error) {
	config, err := pgx.ParseConfig(NormalizePostgresURL(strings.TrimSpace(databaseURL)))
	if err != nil {
		return nil, fmt.Errorf("parse postgresql migration database url: %w", err)
	}
	if _, configured := config.RuntimeParams["lock_timeout"]; !configured {
		config.RuntimeParams["lock_timeout"] = _defaultMigrationLockTimeout
	}
	return config, nil
}
