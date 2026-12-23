package postgres

import (
	"context"
	"errors"
	"fmt"
	"math"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
)

const _photoOnlineWindow = 5 * time.Minute

type DocumentRepository struct {
	pool    *pgxpool.Pool
	queries *databasepostgres.Queries
}

var _ app.DocumentStore = (*DocumentRepository)(nil)

func NewDocumentRepository(pool *pgxpool.Pool) (*DocumentRepository, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	return &DocumentRepository{
		pool:    pool,
		queries: databasepostgres.New(pool),
	}, nil
}

func (repository *DocumentRepository) Create(
	ctx context.Context,
	item domain.Document,
) (domain.Document, []string, error) {
	if err := repository.validate(); err != nil {
		return domain.Document{}, nil, err
	}
	driverID, err := pgutil.ToPositiveInt32(item.DriverID, "driver id")
	if err != nil {
		return domain.Document{}, nil, err
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("begin driver document transaction: %w", err)
	}
	defer func() {
		platformdatabase.Rollback(ctx, transaction)
	}()
	queries := repository.queries.WithTx(transaction)
	if err := queries.LockDriverDocumentUploads(ctx, driverID); err != nil {
		return domain.Document{}, nil, fmt.Errorf("lock driver document uploads: %w", err)
	}
	renewableBy := time.Now().UTC().Add(app.ExpiryReminderWindow)
	locked, err := queries.IsDriverDocumentLocked(ctx, databasepostgres.IsDriverDocumentLockedParams{
		RenewableBy:  toDate(&renewableBy),
		DriverID:     driverID,
		DocumentType: string(item.Type),
	})
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("check locked driver document: %w", err)
	}
	if locked {
		return domain.Document{}, nil, domain.ErrDocumentLocked
	}
	reused, err := queries.DriverDocumentReusedAcrossTypes(
		ctx,
		databasepostgres.DriverDocumentReusedAcrossTypesParams{
			DriverID:       driverID,
			DocumentType:   string(item.Type),
			ChecksumSha256: item.ChecksumSHA256,
		},
	)
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("check reused driver document: %w", err)
	}
	if reused {
		return domain.Document{}, nil, domain.ErrDocumentReused
	}
	replacedKeys, err := queries.DeletePendingDriverDocumentsOfType(
		ctx,
		databasepostgres.DeletePendingDriverDocumentsOfTypeParams{
			DriverID:     driverID,
			DocumentType: string(item.Type),
		},
	)
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("remove replaced pending driver documents: %w", err)
	}
	created, err := queries.CreateDriverDocument(ctx, databasepostgres.CreateDriverDocumentParams{
		DriverID:       driverID,
		DocumentType:   string(item.Type),
		StorageKey:     item.StorageKey,
		Status:         string(item.Status),
		ContentType:    item.ContentType,
		SizeBytes:      item.SizeBytes,
		ChecksumSha256: item.ChecksumSHA256,
	})
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("create driver document: %w", err)
	}
	document, err := fromPostgresDocument(created)
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("map created driver document: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Document{}, nil, fmt.Errorf("commit driver document transaction: %w", err)
	}
	return document, replacedKeys, nil
}

func (repository *DocumentRepository) Get(ctx context.Context, id int) (domain.Document, error) {
	if err := repository.validate(); err != nil {
		return domain.Document{}, err
	}
	documentID, err := pgutil.ToPositiveInt32(id, "document id")
	if err != nil {
		return domain.Document{}, err
	}
	item, err := repository.queries.GetDriverDocumentByID(ctx, documentID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("find driver document: %w", err)
	}
	document, err := fromPostgresDocument(item)
	if err != nil {
		return domain.Document{}, fmt.Errorf("map driver document: %w", err)
	}
	return document, nil
}

func (repository *DocumentRepository) DriverPhotoForPassenger(
	ctx context.Context,
	driverID int,
	passengerID int,
) (domain.Document, error) {
	if err := repository.validate(); err != nil {
		return domain.Document{}, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return domain.Document{}, err
	}
	dbPassengerID, err := pgutil.ToPositiveInt32(passengerID, "passenger id")
	if err != nil {
		return domain.Document{}, err
	}
	item, err := repository.queries.GetDriverPhotoForPassenger(ctx, databasepostgres.GetDriverPhotoForPassengerParams{
		DriverID:    dbDriverID,
		PhotoType:   string(domain.FacePhoto),
		PassengerID: dbPassengerID,
		OnlineSince: pgutil.ToTimestamptz(time.Now().UTC().Add(-_photoOnlineWindow)),
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("find driver photo: %w", err)
	}
	return fromPostgresDocument(item)
}

func (repository *DocumentRepository) DriverStanding(ctx context.Context, driverID int) (domain.Standing, error) {
	if err := repository.validate(); err != nil {
		return domain.Standing{}, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return domain.Standing{}, err
	}
	verified, err := repository.queries.IsDriverVerified(ctx, dbDriverID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Standing{}, nil
	}
	if err != nil {
		return domain.Standing{}, fmt.Errorf("read driver verification: %w", err)
	}
	if !verified {
		return domain.Standing{}, nil
	}
	unmet, err := repository.queries.ListUnmetDriverDocuments(ctx, databasepostgres.ListUnmetDriverDocumentsParams{
		RequiredTypes: domain.RequiredTypeNames(),
		DriverID:      dbDriverID,
	})
	if err != nil {
		return domain.Standing{}, fmt.Errorf("check required driver documents: %w", err)
	}
	return domain.Standing{Verified: true, CanGoOnline: len(unmet) == 0}, nil
}

func (repository *DocumentRepository) ListByDriver(
	ctx context.Context,
	driverID int,
	limit int,
) ([]domain.Document, error) {
	if err := repository.validate(); err != nil {
		return nil, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToNonNegativeInt32(limit, "limit")
	if err != nil {
		return nil, err
	}
	items, err := repository.queries.ListDriverDocumentsByDriverID(
		ctx,
		databasepostgres.ListDriverDocumentsByDriverIDParams{
			DriverID: dbDriverID,
			Limit:    dbLimit,
		},
	)
	if err != nil {
		return nil, fmt.Errorf("list driver documents: %w", err)
	}
	documents, err := fromPostgresDocuments(items)
	if err != nil {
		return nil, fmt.Errorf("map driver documents: %w", err)
	}
	return documents, nil
}

func (repository *DocumentRepository) ListForReview(
	ctx context.Context,
	status domain.Status,
	limit int,
	offset int,
) ([]domain.Document, error) {
	if err := repository.validate(); err != nil {
		return nil, err
	}
	if limit == math.MaxInt {
		return nil, errors.New("limit exceeds PostgreSQL integer range")
	}
	dbLimit, err := pgutil.ToNonNegativeInt32(limit+1, "limit")
	if err != nil {
		return nil, err
	}
	dbOffset, err := pgutil.ToNonNegativeInt32(offset, "offset")
	if err != nil {
		return nil, err
	}
	items, err := repository.queries.ListDriverDocumentsForReview(ctx, databasepostgres.ListDriverDocumentsForReviewParams{
		Status: string(status),
		Limit:  dbLimit,
		Offset: dbOffset,
	})
	if err != nil {
		return nil, fmt.Errorf("list driver documents for review: %w", err)
	}
	documents, err := fromPostgresDocuments(items)
	if err != nil {
		return nil, fmt.Errorf("map driver document review queue: %w", err)
	}
	return documents, nil
}

func (repository *DocumentRepository) Review(
	ctx context.Context,
	id int,
	reviewerID int,
	decision domain.ReviewDecision,
) (domain.Document, *domain.ApprovedDriver, error) {
	status := decision.Status
	if err := repository.validate(); err != nil {
		return domain.Document{}, nil, err
	}
	documentID, err := pgutil.ToPositiveInt32(id, "document id")
	if err != nil {
		return domain.Document{}, nil, err
	}
	dbReviewerID, err := pgutil.ToPositiveInt32(reviewerID, "reviewer id")
	if err != nil {
		return domain.Document{}, nil, err
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("begin driver document review transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	txQueries := repository.queries.WithTx(transaction)
	updated, err := txQueries.ReviewDriverDocument(ctx, databasepostgres.ReviewDriverDocumentParams{
		ID:              documentID,
		Status:          string(status),
		ReviewedAt:      pgutil.ToTimestamptz(time.Now().UTC()),
		ReviewedBy:      pgtype.Int4{Int32: dbReviewerID, Valid: true},
		RejectionReason: decision.Reason,
		ExpiresOn:       toDate(decision.ExpiresOn),
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Document{}, nil, repository.reviewMiss(ctx, documentID)
	}
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("review driver document: %w", err)
	}
	var approved *domain.ApprovedDriver
	if status == domain.Approved {
		verifiedCount, err := txQueries.MarkDriverVerifiedWhenDocumentsApproved(
			ctx,
			databasepostgres.MarkDriverVerifiedWhenDocumentsApprovedParams{
				DriverID:      updated.DriverID,
				RequiredTypes: domain.RequiredTypeNames(),
			},
		)
		if err != nil {
			return domain.Document{}, nil, fmt.Errorf("verify driver after document approval: %w", err)
		}
		if verifiedCount > 0 {
			account, err := txQueries.GetUserByID(ctx, updated.DriverID)
			if err != nil {
				return domain.Document{}, nil, fmt.Errorf("load approved driver: %w", err)
			}
			approved = &domain.ApprovedDriver{Name: pgutil.TextValue(account.Name), Email: account.Email}
		}
	}
	reviewedType := domain.Type(updated.DocumentType)
	title, body := domain.ReviewNotice(reviewedType, status, decision.Reason)
	if err := txQueries.NotifyDriverDocumentReviewed(ctx, databasepostgres.NotifyDriverDocumentReviewedParams{
		UserID: updated.DriverID,
		Title:  title,
		Body:   body,
	}); err != nil {
		return domain.Document{}, nil, fmt.Errorf("notify driver of document review: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Document{}, nil, fmt.Errorf("commit driver document review: %w", err)
	}
	document, err := fromPostgresDocument(updated)
	if err != nil {
		return domain.Document{}, nil, fmt.Errorf("map reviewed driver document: %w", err)
	}
	return document, approved, nil
}

func (repository *DocumentRepository) reviewMiss(ctx context.Context, documentID int32) error {
	_, err := repository.queries.GetDriverDocumentByID(ctx, documentID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.ErrDocumentNotFound
	}
	if err != nil {
		return fmt.Errorf("check driver document review state: %w", err)
	}
	return domain.ErrDocumentFinalized
}

func (repository *DocumentRepository) validate() error {
	if repository == nil {
		return errors.New("postgresql document repository is not initialized")
	}
	if repository.pool == nil || repository.queries == nil {
		return errors.New("postgresql document repository is not initialized")
	}
	return nil
}

func fromPostgresDocuments(items []databasepostgres.DriverDocument) ([]domain.Document, error) {
	result := make([]domain.Document, 0, len(items))
	for _, item := range items {
		document, err := fromPostgresDocument(item)
		if err != nil {
			return nil, err
		}
		result = append(result, document)
	}
	return result, nil
}

func fromPostgresDocument(item databasepostgres.DriverDocument) (domain.Document, error) {
	if !item.CreatedAt.Valid {
		return domain.Document{}, errors.New("driver document creation time is null")
	}
	document := domain.Document{
		ID:             int(item.ID),
		DriverID:       int(item.DriverID),
		Type:           domain.Type(item.DocumentType),
		StorageKey:     item.StorageKey,
		Status:         domain.Status(item.Status),
		ContentType:    item.ContentType,
		SizeBytes:      item.SizeBytes,
		ChecksumSHA256: item.ChecksumSha256,
		CreatedAt:      item.CreatedAt.Time,
	}
	if item.ReviewedAt.Valid {
		reviewedAt := item.ReviewedAt.Time
		document.ReviewedAt = &reviewedAt
	}
	if item.ReviewedBy.Valid {
		reviewedBy := int(item.ReviewedBy.Int32)
		document.ReviewedBy = &reviewedBy
	}
	document.Reason = item.RejectionReason
	if item.ExpiresOn.Valid {
		expiresOn := item.ExpiresOn.Time
		document.ExpiresOn = &expiresOn
	}
	if item.ExpiryReminderSentAt.Valid {
		remindedAt := item.ExpiryReminderSentAt.Time
		document.RemindedAt = &remindedAt
	}
	return document, nil
}

func toDate(value *time.Time) pgtype.Date {
	if value == nil {
		return pgtype.Date{}
	}
	return pgtype.Date{Time: *value, Valid: true}
}

func (repository *DocumentRepository) Reopen(ctx context.Context, id int) (domain.Document, error) {
	if err := repository.validate(); err != nil {
		return domain.Document{}, err
	}
	documentID, err := pgutil.ToPositiveInt32(id, "document id")
	if err != nil {
		return domain.Document{}, err
	}
	current, err := repository.queries.GetDriverDocumentByID(ctx, documentID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("load driver document to reopen: %w", err)
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.Document{}, fmt.Errorf("begin driver document reopen transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	txQueries := repository.queries.WithTx(transaction)
	if err := txQueries.LockDriverDocumentUploads(ctx, current.DriverID); err != nil {
		return domain.Document{}, fmt.Errorf("lock driver document uploads: %w", err)
	}
	reopened, err := txQueries.ReopenRejectedDriverDocument(ctx, documentID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Document{}, domain.ErrNotReopenable
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("reopen driver document: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Document{}, fmt.Errorf("commit driver document reopen: %w", err)
	}
	return fromPostgresDocument(reopened)
}

func (repository *DocumentRepository) RemindExpiry(
	ctx context.Context,
	id int,
	sentAt time.Time,
) (domain.Document, error) {
	if err := repository.validate(); err != nil {
		return domain.Document{}, err
	}
	documentID, err := pgutil.ToPositiveInt32(id, "document id")
	if err != nil {
		return domain.Document{}, err
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.Document{}, fmt.Errorf("begin expiry reminder transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	txQueries := repository.queries.WithTx(transaction)
	reminded, err := txQueries.MarkDriverDocumentExpiryReminded(
		ctx,
		databasepostgres.MarkDriverDocumentExpiryRemindedParams{ID: documentID, SentAt: pgutil.ToTimestamptz(sentAt)},
	)
	if errors.Is(err, pgx.ErrNoRows) {
		if _, lookupErr := repository.queries.GetDriverDocumentByID(ctx, documentID); errors.Is(lookupErr, pgx.ErrNoRows) {
			return domain.Document{}, domain.ErrDocumentNotFound
		}
		return domain.Document{}, domain.ErrNoExpiryDate
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("mark expiry reminder: %w", err)
	}
	if err := notifyExpiry(ctx, txQueries, reminded, sentAt); err != nil {
		return domain.Document{}, err
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Document{}, fmt.Errorf("commit expiry reminder: %w", err)
	}
	return fromPostgresDocument(reminded)
}

func (repository *DocumentRepository) RemindDueExpiries(
	ctx context.Context,
	window domain.ExpiryWindow,
) (int, error) {
	if err := repository.validate(); err != nil {
		return 0, err
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return 0, fmt.Errorf("begin expiry reminders transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	txQueries := repository.queries.WithTx(transaction)
	reminded, err := txQueries.MarkDueDriverDocumentExpiryReminders(
		ctx,
		databasepostgres.MarkDueDriverDocumentExpiryRemindersParams{
			SentAt:       pgutil.ToTimestamptz(window.SentAt),
			ExpiresFrom:  pgtype.Date{Time: window.ExpiresFrom, Valid: true},
			DueBy:        pgtype.Date{Time: window.DueBy, Valid: true},
			RemindBefore: pgutil.ToTimestamptz(window.RemindBefore),
		},
	)
	if err != nil {
		return 0, fmt.Errorf("mark due expiry reminders: %w", err)
	}
	for _, document := range reminded {
		if err := notifyExpiry(ctx, txQueries, document, window.SentAt); err != nil {
			return 0, err
		}
	}
	if err := transaction.Commit(ctx); err != nil {
		return 0, fmt.Errorf("commit expiry reminders: %w", err)
	}
	return len(reminded), nil
}

func notifyExpiry(
	ctx context.Context,
	queries *databasepostgres.Queries,
	document databasepostgres.DriverDocument,
	today time.Time,
) error {
	if !document.ExpiresOn.Valid {
		return domain.ErrNoExpiryDate
	}
	title, body := domain.ExpiryNotice(domain.Type(document.DocumentType), document.ExpiresOn.Time, today)
	if err := queries.NotifyDriverDocumentReviewed(ctx, databasepostgres.NotifyDriverDocumentReviewedParams{
		UserID: document.DriverID,
		Title:  title,
		Body:   body,
	}); err != nil {
		return fmt.Errorf("notify driver of document expiry: %w", err)
	}
	return nil
}
