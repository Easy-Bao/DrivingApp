package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
)

func RequireBookingAllowed(
	ctx context.Context,
	queries *databasepostgres.Queries,
	passengerID int32,
	now time.Time,
) error {
	if queries == nil {
		return errors.New("booking pause queries are required")
	}
	rows, err := queries.ListPassengerCancellationsSince(ctx, databasepostgres.ListPassengerCancellationsSinceParams{
		PassengerID: passengerID,
		Since:       pgutil.ToTimestamptz(now.Add(-domain.BookingPauseWindow)),
	})
	if err != nil {
		return fmt.Errorf("read recent passenger cancellations: %w", err)
	}
	cancellations := make([]domain.PassengerCancellation, 0, len(rows))
	for _, row := range rows {
		if !row.AcceptedAt.Valid || !row.CancelledAt.Valid {
			continue
		}
		cancellations = append(cancellations, domain.PassengerCancellation{
			AcceptedAt:  row.AcceptedAt.Time,
			CancelledAt: row.CancelledAt.Time,
		})
	}
	return domain.RequireBookingAllowed(cancellations, now)
}
