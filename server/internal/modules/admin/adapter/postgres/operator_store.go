package postgres

import (
	"context"
	"errors"
	"fmt"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.OperatorStore = (*StatsReader)(nil)

func (reader *StatsReader) Operators(ctx context.Context, limit int) ([]domain.Operator, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ListAdminOperators(ctx, clampRowLimit(limit, adminapp.OperatorListLimit+1))
	if err != nil {
		return nil, fmt.Errorf("list operators: %w", err)
	}
	operators := make([]domain.Operator, 0, len(rows))
	for _, row := range rows {
		operators = append(operators, domain.Operator{
			ID:    int(row.ID),
			Name:  row.Name,
			Email: row.Email,
			Phone: row.Phone,
			Standing: domain.AccountStanding{
				Status:           row.AccountStatus,
				SuspensionReason: row.SuspensionReason,
				SuspendedAt:      optionalTime(row.SuspendedAt),
			},
			JoinedAt:     row.CreatedAt.Time,
			LastActiveAt: optionalTime(row.LastActiveAt),
			ActionCount:  row.ActionCount,
		})
	}
	return operators, nil
}

func (reader *StatsReader) AuditEvents(
	ctx context.Context,
	view domain.AuditView,
	query domain.ListQuery,
	limit int,
) ([]domain.AuditEvent, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminAuditEvents(ctx, databasepostgres.ListAdminAuditEventsParams{
		AdminsOnly: view != domain.AuditViewAll,
		CursorAt:   cursorAt,
		CursorID:   cursorID,
		Search:     query.SearchPattern(),
		SearchID:   query.SearchRecordID(),
		RowLimit:   clampRowLimit(limit, adminapp.AuditListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("list audit events: %w", err)
	}
	events := make([]domain.AuditEvent, 0, len(rows))
	for _, row := range rows {
		events = append(events, domain.AuditEvent{
			ID:         int(row.ID),
			ActorID:    int(row.ActorID),
			ActorName:  row.ActorName,
			ActorRole:  row.ActorRole,
			Action:     row.Action,
			TargetType: row.TargetType,
			TargetID:   row.TargetID,
			Outcome:    row.Outcome,
			CreatedAt:  row.CreatedAt.Time,
		})
	}
	return events, nil
}

func (reader *StatsReader) RecordAuditEvent(ctx context.Context, record domain.AuditRecord) error {
	if err := reader.validate(); err != nil {
		return err
	}
	actorID, err := pgutil.ToPositiveInt32(record.ActorID, "audit actor id")
	if err != nil {
		return err
	}
	target := pgtype.Text{}
	if record.TargetID != "" {
		target = pgtype.Text{String: record.TargetID, Valid: true}
	}
	if err := reader.queries.RecordAdminAuditEvent(ctx, databasepostgres.RecordAdminAuditEventParams{
		ActorID:    actorID,
		Action:     record.Action,
		TargetType: record.TargetType,
		TargetID:   target,
		Outcome:    "success",
		RequestID:  record.RequestID,
	}); err != nil {
		return fmt.Errorf("write audit event: %w", err)
	}
	return nil
}

func (reader *StatsReader) UpdateAccountName(ctx context.Context, id int, name string) error {
	if err := reader.validate(); err != nil {
		return err
	}
	dbID, err := pgutil.ToPositiveInt32(id, "admin account id")
	if err != nil {
		return domain.ErrAccountNotFound
	}
	if _, err := reader.queries.UpdateAdminAccountName(ctx, databasepostgres.UpdateAdminAccountNameParams{
		ID:   dbID,
		Name: pgtype.Text{String: name, Valid: true},
	}); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.ErrAccountNotFound
		}
		return fmt.Errorf("update admin name: %w", err)
	}
	return nil
}
