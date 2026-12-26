package postgres

import (
	"context"
	"fmt"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

var _ adminapp.PaymentStore = (*StatsReader)(nil)

func (reader *StatsReader) DriverEarnings(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.DriverEarnings, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminDriverEarnings(ctx, databasepostgres.ListAdminDriverEarningsParams{
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.PaymentListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read driver earnings: %w", err)
	}
	earnings := make([]domain.DriverEarnings, 0, len(rows))
	for _, row := range rows {
		earnings = append(earnings, domain.DriverEarnings{
			DriverID:       int(row.ID),
			Name:           row.Name,
			Phone:          row.Phone,
			PlateNumber:    row.PlateNumber,
			AccountStatus:  row.AccountStatus,
			CompletedTrips: row.CompletedTrips,
			FaresAmount:    row.FaresAmount,
			LastTripAt:     pgutil.OptionalTime(row.LastTripAt),
		})
	}
	return earnings, nil
}
