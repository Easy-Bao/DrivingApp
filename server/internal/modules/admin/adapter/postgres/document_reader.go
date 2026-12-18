package postgres

import (
	"context"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.DocumentReader = (*StatsReader)(nil)

func optionalTime(value pgtype.Timestamptz) *time.Time {
	if !value.Valid {
		return nil
	}
	at := value.Time
	return &at
}

func (reader *StatsReader) DriverDocuments(
	ctx context.Context,
	view domain.DocumentView,
	expiringBy time.Time,
	limit int,
) ([]domain.DriverDocument, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ListAdminDriverDocuments(ctx, databasepostgres.ListAdminDriverDocumentsParams{
		View:       string(view),
		ExpiringBy: pgtype.Date{Time: expiringBy, Valid: true},
		RowLimit:   clampRowLimit(limit, adminapp.DocumentListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read driver documents: %w", err)
	}
	documents := make([]domain.DriverDocument, 0, len(rows))
	for _, row := range rows {
		document := domain.DriverDocument{
			ID:           int(row.ID),
			DriverID:     int(row.DriverID),
			DriverName:   row.DriverName,
			DriverEmail:  row.DriverEmail,
			DriverPhone:  row.DriverPhone,
			VehicleType:  row.VehicleType,
			PlateNumber:  row.PlateNumber,
			Type:         row.DocumentType,
			Status:       row.Status,
			ContentType:  row.ContentType,
			SizeBytes:    row.SizeBytes,
			SubmittedAt:  row.CreatedAt.Time,
			ReviewedAt:   optionalTime(row.ReviewedAt),
			ReviewerName: row.ReviewerName,
			Reason:       row.RejectionReason,
			RemindedAt:   optionalTime(row.ExpiryReminderSentAt),
			Replaced:     row.Replaced,
		}
		if row.ExpiresOn.Valid {
			expiresOn := row.ExpiresOn.Time
			document.ExpiresOn = &expiresOn
		}
		documents = append(documents, document)
	}
	return documents, nil
}
