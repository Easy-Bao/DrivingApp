package postgres

import (
	"context"
	"fmt"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
)

var _ adminapp.LostItemStore = (*StatsReader)(nil)

func (reader *StatsReader) LostItemReports(ctx context.Context, limit int) ([]domain.LostItemReport, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ListAdminLostItemReports(ctx, clampRowLimit(limit, adminapp.LostItemListLimit+1))
	if err != nil {
		return nil, fmt.Errorf("read lost item reports: %w", err)
	}
	reports := make([]domain.LostItemReport, 0, len(rows))
	for _, row := range rows {
		reports = append(reports, domain.LostItemReport{
			ID:          int(row.ID),
			RideID:      int(row.RideID),
			Reference:   row.BookingReference,
			Description: row.Description,
			Status:      domain.LostItemStatus(row.Status),
			DriverNote:  row.DriverNote,
			ReportedAt:  row.CreatedAt.Time,
			RespondedAt: pgutil.OptionalTime(row.RespondedAt),
			Rider:       domain.TripParty{ID: int(row.PassengerID), Name: row.PassengerName, Phone: row.PassengerPhone},
			Driver:      domain.TripParty{ID: int(row.DriverID), Name: row.DriverName, Phone: row.DriverPhone},
			Pickup:      row.PickupName,
			Dropoff:     row.DropoffName,
		})
	}
	return reports, nil
}
