package postgres

import (
	"context"
	"fmt"
	"math"
	"strconv"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

const announcementSentAction = "announcement.sent"

var _ adminapp.AnnouncementStore = (*StatsReader)(nil)

// SendAnnouncement commits inbox entries, send history, and the audit event together.
// The recipient count measures queued inbox entries, not completed push deliveries.
func (reader *StatsReader) SendAnnouncement(
	ctx context.Context,
	adminID int,
	draft domain.AnnouncementDraft,
	requestID string,
) (domain.Announcement, error) {
	if err := reader.validate(); err != nil {
		return domain.Announcement{}, err
	}
	sentBy, err := pgutil.ToPositiveInt32(adminID, "admin id")
	if err != nil {
		return domain.Announcement{}, err
	}
	roles := draft.Audience.Roles()
	if roles == nil {
		return domain.Announcement{}, domain.ErrAnnouncementAudience
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return domain.Announcement{}, fmt.Errorf("begin announcement: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := reader.queries.WithTx(transaction)

	recipients, err := queries.QueueAnnouncementNotifications(ctx, databasepostgres.QueueAnnouncementNotificationsParams{
		Title: draft.Title,
		Body:  draft.Body,
		Roles: roles,
	})
	if err != nil {
		return domain.Announcement{}, fmt.Errorf("queue announcement notifications: %w", err)
	}
	if recipients == 0 {
		return domain.Announcement{}, domain.ErrAnnouncementNoRecipients
	}
	if recipients > math.MaxInt32 {
		return domain.Announcement{}, fmt.Errorf("announcement recipients %d exceed the stored range", recipients)
	}
	created, err := queries.CreateAnnouncement(ctx, databasepostgres.CreateAnnouncementParams{
		Audience:       string(draft.Audience),
		Title:          draft.Title,
		Body:           draft.Body,
		RecipientCount: int32(recipients),
		SentBy:         pgtype.Int4{Int32: sentBy, Valid: true},
	})
	if err != nil {
		return domain.Announcement{}, fmt.Errorf("record announcement: %w", err)
	}
	if _, err := queries.CreateAuditEvent(ctx, databasepostgres.CreateAuditEventParams{
		ActorID:    sentBy,
		Action:     announcementSentAction,
		TargetType: "announcement",
		TargetID:   pgutil.ToText(strconv.Itoa(int(created.ID))),
		Outcome:    "success",
		RequestID:  requestID,
	}); err != nil {
		return domain.Announcement{}, fmt.Errorf("record announcement audit: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Announcement{}, fmt.Errorf("commit announcement: %w", err)
	}
	return domain.Announcement{
		ID:             int(created.ID),
		Audience:       draft.Audience,
		Title:          draft.Title,
		Body:           draft.Body,
		RecipientCount: int(recipients),
		CreatedAt:      created.CreatedAt.Time,
	}, nil
}

func (reader *StatsReader) Announcements(ctx context.Context, limit int) ([]domain.Announcement, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	rows, err := reader.queries.ListAnnouncements(ctx, clampRowLimit(limit, adminapp.AnnouncementListLimit))
	if err != nil {
		return nil, fmt.Errorf("read announcements: %w", err)
	}
	announcements := make([]domain.Announcement, 0, len(rows))
	for _, row := range rows {
		announcements = append(announcements, domain.Announcement{
			ID:             int(row.ID),
			Audience:       domain.AnnouncementAudience(row.Audience),
			Title:          row.Title,
			Body:           row.Body,
			RecipientCount: int(row.RecipientCount),
			SentByName:     row.SentByName,
			CreatedAt:      row.CreatedAt.Time,
		})
	}
	return announcements, nil
}
