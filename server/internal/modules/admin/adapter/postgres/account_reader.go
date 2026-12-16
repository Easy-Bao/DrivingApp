package postgres

import (
	"context"
	"errors"
	"fmt"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	"github.com/jackc/pgx/v5"
)

var _ adminapp.AccountReader = (*StatsReader)(nil)

func (reader *StatsReader) Account(ctx context.Context, id int) (domain.Account, error) {
	if err := reader.validate(); err != nil {
		return domain.Account{}, err
	}
	dbID, err := pgutil.ToPositiveInt32(id, "admin account id")
	if err != nil {
		return domain.Account{}, domain.ErrAccountNotFound
	}
	row, err := reader.queries.GetAdminAccount(ctx, dbID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Account{}, domain.ErrAccountNotFound
	}
	if err != nil {
		return domain.Account{}, fmt.Errorf("read admin account: %w", err)
	}
	return domain.Account{
		ID:       int(row.ID),
		Name:     row.Name,
		Email:    row.Email,
		Phone:    row.Phone,
		Role:     row.Role,
		Status:   row.AccountStatus,
		JoinedAt: row.CreatedAt.Time,
	}, nil
}
