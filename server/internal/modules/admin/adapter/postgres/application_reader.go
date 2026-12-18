package postgres

import (
	"context"
	"fmt"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.ApplicationReader = (*StatsReader)(nil)

func (reader *StatsReader) DriverApplications(
	ctx context.Context,
	driverID *int,
	limit int,
) ([]domain.DriverApplication, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	params := databasepostgres.ListAdminDriverApplicantsParams{
		RowLimit: clampRowLimit(limit, adminapp.ApplicationListLimit+1),
	}
	if driverID != nil {
		dbDriverID, err := pgutil.ToPositiveInt32(*driverID, "driver id")
		if err != nil {
			return nil, nil
		}
		params.DriverID = pgtype.Int4{Int32: dbDriverID, Valid: true}
	}
	rows, err := reader.queries.ListAdminDriverApplicants(ctx, params)
	if err != nil {
		return nil, fmt.Errorf("read driver applicants: %w", err)
	}
	if len(rows) == 0 {
		return nil, nil
	}
	applications := make([]domain.DriverApplication, 0, len(rows))
	index := make(map[int32]int, len(rows))
	ids := make([]int32, 0, len(rows))
	for _, row := range rows {
		index[row.ID] = len(applications)
		ids = append(ids, row.ID)
		applications = append(applications, domain.DriverApplication{
			DriverID:      int(row.ID),
			Name:          row.Name,
			Email:         row.Email,
			Phone:         row.Phone,
			VehicleType:   row.VehicleType,
			PlateNumber:   row.PlateNumber,
			Verified:      row.IsVerified,
			AccountStatus: row.AccountStatus,
			AppliedAt:     row.CreatedAt.Time,
		})
	}
	documents, err := reader.queries.ListLatestDriverDocumentsForDrivers(ctx, ids)
	if err != nil {
		return nil, fmt.Errorf("read applicant documents: %w", err)
	}
	for _, row := range documents {
		position, ok := index[row.DriverID]
		if !ok {
			continue
		}
		document := domain.ApplicationDocument{
			ID:          int(row.ID),
			Type:        row.DocumentType,
			Status:      row.Status,
			ContentType: row.ContentType,
			SubmittedAt: row.CreatedAt.Time,
			Reason:      row.RejectionReason,
		}
		if row.ExpiresOn.Valid {
			expiresOn := row.ExpiresOn.Time
			document.ExpiresOn = &expiresOn
		}
		applications[position].Documents = append(applications[position].Documents, document)
	}
	return applications, nil
}
