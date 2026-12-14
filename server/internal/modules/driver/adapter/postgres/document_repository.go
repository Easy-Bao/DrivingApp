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

func (repository *DocumentRepository) IsDriverVerified(ctx context.Context, driverID int) (bool, error) {
	if err := repository.validate(); err != nil {
		return false, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return false, err
	}
	verified, err := repository.queries.IsDriverVerified(ctx, dbDriverID)
	if errors.Is(err, pgx.ErrNoRows) {
		return false, nil
	}
	if err != nil {
		return false, fmt.Errorf("read driver verification: %w", err)
	}
	return verified, nil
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
	status domain.Status,
) (domain.Document, error) {
	if err := repository.validate(); err != nil {
		return domain.Document{}, err
	}
	documentID, err := pgutil.ToPositiveInt32(id, "document id")
	if err != nil {
		return domain.Document{}, err
	}
	dbReviewerID, err := pgutil.ToPositiveInt32(reviewerID, "reviewer id")
	if err != nil {
		return domain.Document{}, err
	}
	transaction, err := repository.pool.Begin(ctx)
	if err != nil {
		return domain.Document{}, fmt.Errorf("begin driver document review transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	txQueries := repository.queries.WithTx(transaction)
	updated, err := txQueries.ReviewDriverDocument(ctx, databasepostgres.ReviewDriverDocumentParams{
		ID:         documentID,
		Status:     string(status),
		ReviewedAt: pgutil.ToTimestamptz(time.Now().UTC()),
		ReviewedBy: pgtype.Int4{Int32: dbReviewerID, Valid: true},
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return repository.reviewMiss(ctx, documentID)
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("review driver document: %w", err)
	}
	if status == domain.Approved {
		if _, err := txQueries.MarkDriverVerifiedWhenDocumentsApproved(
			ctx,
			databasepostgres.MarkDriverVerifiedWhenDocumentsApprovedParams{
				DriverID:      updated.DriverID,
				RequiredTypes: requiredTypeNames(),
			},
		); err != nil {
			return domain.Document{}, fmt.Errorf("verify driver after document approval: %w", err)
		}
	}
	reviewedType := domain.Type(updated.DocumentType)
	title, body := domain.ReviewNotice(reviewedType, status)
	if err := txQueries.NotifyDriverDocumentReviewed(ctx, databasepostgres.NotifyDriverDocumentReviewedParams{
		UserID: updated.DriverID,
		Title:  title,
		Body:   body,
	}); err != nil {
		return domain.Document{}, fmt.Errorf("notify driver of document review: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.Document{}, fmt.Errorf("commit driver document review: %w", err)
	}
	document, err := fromPostgresDocument(updated)
	if err != nil {
		return domain.Document{}, fmt.Errorf("map reviewed driver document: %w", err)
	}
	return document, nil
}

func requiredTypeNames() []string {
	required := domain.RequiredTypes()
	names := make([]string, 0, len(required))
	for _, documentType := range required {
		names = append(names, string(documentType))
	}
	return names
}

func (repository *DocumentRepository) reviewMiss(ctx context.Context, documentID int32) (domain.Document, error) {
	_, err := repository.queries.GetDriverDocumentByID(ctx, documentID)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	if err != nil {
		return domain.Document{}, fmt.Errorf("check driver document review state: %w", err)
	}
	return domain.Document{}, domain.ErrDocumentFinalized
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
	return document, nil
}
