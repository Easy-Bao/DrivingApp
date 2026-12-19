package postgres

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
)

var _ adminapp.ReviewStore = (*StatsReader)(nil)

func (reader *StatsReader) Reviews(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.ManagedReview, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	cursorKind := ""
	if query.After != nil {
		cursorKind = query.After.Tag
	}
	rows, err := reader.queries.ListAdminReviews(ctx, databasepostgres.ListAdminReviewsParams{
		CursorAt:   cursorAt,
		CursorKind: cursorKind,
		CursorID:   cursorID,
		Search:     query.SearchPattern(),
		SearchID:   query.SearchRecordID(),
		RowLimit:   clampRowLimit(limit, adminapp.ReviewListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read reviews: %w", err)
	}
	reviews := make([]domain.ManagedReview, 0, len(rows))
	for _, row := range rows {
		reviews = append(reviews, domain.ManagedReview{
			Kind:         domain.ReviewKind(row.Kind),
			ID:           int(row.ID),
			RideID:       int(row.RideID),
			Reference:    row.Reference,
			AuthorID:     int(row.AuthorID),
			AuthorName:   row.AuthorName,
			SubjectID:    int(row.SubjectID),
			SubjectName:  row.SubjectName,
			Rating:       row.Rating,
			Comment:      row.Comment,
			CreatedAt:    row.CreatedAt.Time,
			Hidden:       row.Hidden,
			HiddenReason: row.HiddenReason,
			HiddenAt:     pgutil.OptionalTime(row.HiddenAt),
			HiddenByName: row.HiddenByName,
		})
	}
	return reviews, nil
}

func (reader *StatsReader) HideReviewComment(
	ctx context.Context,
	reviewID int,
	adminID int,
	reason string,
	at time.Time,
) error {
	if err := reader.validate(); err != nil {
		return err
	}
	dbReviewID, err := pgutil.ToPositiveInt32(reviewID, "review id")
	if err != nil {
		return domain.ErrReviewNotFound
	}
	hiddenBy, err := optionalAdminID(adminID)
	if err != nil {
		return err
	}
	transaction, err := reader.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin review moderation: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := reader.queries.WithTx(transaction)
	comment, err := queries.GetReviewComment(ctx, dbReviewID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.ErrReviewNotFound
	}
	if err != nil {
		return fmt.Errorf("read review comment: %w", err)
	}
	if strings.TrimSpace(comment) == "" {
		return domain.ErrReviewHasNoComment
	}
	if err := queries.HideReviewComment(ctx, databasepostgres.HideReviewCommentParams{
		ReviewID: dbReviewID,
		Reason:   reason,
		HiddenBy: hiddenBy,
		HiddenAt: pgutil.ToTimestamptz(at),
	}); err != nil {
		return fmt.Errorf("record hidden review comment: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit review moderation: %w", err)
	}
	return nil
}

func (reader *StatsReader) RestoreReviewComment(ctx context.Context, reviewID int) error {
	if err := reader.validate(); err != nil {
		return err
	}
	dbReviewID, err := pgutil.ToPositiveInt32(reviewID, "review id")
	if err != nil {
		return domain.ErrReviewNotFound
	}
	restored, err := reader.queries.RestoreReviewComment(ctx, dbReviewID)
	if err != nil {
		return fmt.Errorf("restore review comment: %w", err)
	}
	if restored > 0 {
		return nil
	}
	_, err = reader.queries.GetReviewComment(ctx, dbReviewID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.ErrReviewNotFound
	}
	if err != nil {
		return fmt.Errorf("read review comment: %w", err)
	}
	return domain.ErrReviewNotHidden
}
