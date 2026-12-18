package postgres

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
)

type PricingStore struct {
	queries *databasepostgres.Queries
}

var _ application.PricingStore = (*PricingStore)(nil)

func NewPricingStore(pool *pgxpool.Pool) (*PricingStore, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	return &PricingStore{queries: databasepostgres.New(pool)}, nil
}

func (store *PricingStore) LoadPricing(ctx context.Context) (application.StoredPricing, bool, error) {
	row, err := store.queries.GetPricingSettings(ctx)
	if errors.Is(err, pgx.ErrNoRows) {
		return application.StoredPricing{}, false, nil
	}
	if err != nil {
		return application.StoredPricing{}, false, fmt.Errorf("read pricing settings: %w", err)
	}
	var config application.PricingConfig
	if err := json.Unmarshal(row.Config, &config); err != nil {
		return application.StoredPricing{}, false, fmt.Errorf("decode pricing settings: %w", err)
	}
	return application.StoredPricing{
		Config:        config,
		UpdatedAt:     row.UpdatedAt.Time,
		UpdatedByName: row.UpdatedByName,
	}, true, nil
}

func (store *PricingStore) SavePricing(
	ctx context.Context,
	config application.PricingConfig,
	adminID int,
	at time.Time,
) (application.StoredPricing, error) {
	encoded, err := json.Marshal(config)
	if err != nil {
		return application.StoredPricing{}, fmt.Errorf("encode pricing settings: %w", err)
	}
	editor := pgtype.Int4{}
	if adminID > 0 {
		dbAdminID, err := pgutil.ToPositiveInt32(adminID, "admin id")
		if err != nil {
			return application.StoredPricing{}, err
		}
		editor = pgtype.Int4{Int32: dbAdminID, Valid: true}
	}
	updatedAt, err := store.queries.SavePricingSettings(ctx, databasepostgres.SavePricingSettingsParams{
		Config:    encoded,
		UpdatedBy: editor,
		UpdatedAt: pgtype.Timestamptz{Time: at, Valid: true},
	})
	if err != nil {
		return application.StoredPricing{}, fmt.Errorf("write pricing settings: %w", err)
	}
	stored, found, err := store.LoadPricing(ctx)
	if err != nil || !found {
		return application.StoredPricing{Config: config, UpdatedAt: updatedAt.Time}, nil
	}
	return stored, nil
}
