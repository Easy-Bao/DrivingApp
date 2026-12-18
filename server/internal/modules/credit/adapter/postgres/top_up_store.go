package postgres

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	platformdatabase "github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

const _topUpReferenceConstraint = "credit_top_ups_reference_key"

var _ creditapp.TopUpStore = (*Store)(nil)

func (store *Store) PaymentDetails(ctx context.Context) (domain.PaymentDetails, error) {
	if err := store.validate(); err != nil {
		return domain.PaymentDetails{}, err
	}
	row, err := store.queries.GetCreditPaymentSettings(ctx)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.PaymentDetails{}, domain.ErrPaymentDetailsMissing
	}
	if err != nil {
		return domain.PaymentDetails{}, fmt.Errorf("read top-up payment details: %w", err)
	}
	details := domain.PaymentDetails{
		BankName:      row.BankName,
		AccountName:   row.AccountName,
		AccountNumber: row.AccountNumber,
		QRStorageKey:  row.QrStorageKey,
		QRContentType: row.QrContentType,
		UpdatedByName: row.UpdatedByName,
	}
	if row.UpdatedAt.Valid {
		details.UpdatedAt = row.UpdatedAt.Time
	}
	return details, nil
}

func (store *Store) SavePaymentDetails(
	ctx context.Context,
	input domain.PaymentDetailsInput,
	qr *creditapp.StoredImage,
	adminID int,
	at time.Time,
) (string, error) {
	if err := store.validate(); err != nil {
		return "", err
	}
	dbAdminID, err := pgutil.ToPositiveInt32(adminID, "admin id")
	if err != nil {
		return "", err
	}
	transaction, err := store.pool.Begin(ctx)
	if err != nil {
		return "", fmt.Errorf("begin payment details transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := store.queries.WithTx(transaction)

	current, err := queries.LockCreditPaymentSettingsQRCode(ctx)
	hasCurrent := err == nil
	if err != nil && !errors.Is(err, pgx.ErrNoRows) {
		return "", fmt.Errorf("lock payment details: %w", err)
	}
	next := creditapp.StoredImage{StorageKey: current.QrStorageKey, ContentType: current.QrContentType}
	if qr != nil {
		next = *qr
	}
	if next.StorageKey == "" {
		return "", domain.ErrPaymentQRCodeRequired
	}
	if _, err := queries.SaveCreditPaymentSettings(ctx, databasepostgres.SaveCreditPaymentSettingsParams{
		BankName:      input.BankName,
		AccountName:   input.AccountName,
		AccountNumber: input.AccountNumber,
		QrStorageKey:  next.StorageKey,
		QrContentType: next.ContentType,
		UpdatedBy:     pgtype.Int4{Int32: dbAdminID, Valid: true},
		UpdatedAt:     pgutil.ToTimestamptz(at),
	}); err != nil {
		return "", fmt.Errorf("save payment details: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return "", fmt.Errorf("commit payment details: %w", err)
	}
	if hasCurrent && qr != nil {
		return current.QrStorageKey, nil
	}
	return "", nil
}

func (store *Store) CreateTopUp(ctx context.Context, topUp creditapp.NewTopUp) (domain.TopUp, error) {
	if err := store.validate(); err != nil {
		return domain.TopUp{}, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(topUp.Request.DriverID, "driver id")
	if err != nil {
		return domain.TopUp{}, err
	}
	transaction, err := store.pool.Begin(ctx)
	if err != nil {
		return domain.TopUp{}, fmt.Errorf("begin top-up transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := store.queries.WithTx(transaction)

	if err := queries.EnsureDriverCreditAccount(ctx, dbDriverID); err != nil {
		return domain.TopUp{}, fmt.Errorf("ensure driver credit account: %w", err)
	}
	if _, err := queries.LockDriverCreditBalance(ctx, dbDriverID); err != nil {
		return domain.TopUp{}, fmt.Errorf("lock driver credit account: %w", err)
	}
	pending, err := queries.CountPendingCreditTopUps(ctx, dbDriverID)
	if err != nil {
		return domain.TopUp{}, fmt.Errorf("count pending top-ups: %w", err)
	}
	if pending >= domain.MaxPendingTopUps {
		return domain.TopUp{}, domain.ErrTooManyPendingTopUps
	}
	created, err := queries.CreateCreditTopUp(ctx, databasepostgres.CreateCreditTopUpParams{
		Reference:        topUp.Reference,
		DriverID:         dbDriverID,
		Amount:           topUp.Request.Amount,
		PaymentMethod:    string(domain.PaymentMethodBankQR),
		PayerReference:   topUp.Request.PayerReference,
		ProofStorageKey:  topUp.Proof.StorageKey,
		ProofContentType: topUp.Proof.ContentType,
	})
	if constraint, ok := pgutil.UniqueConstraint(err); ok && constraint == _topUpReferenceConstraint {
		return domain.TopUp{}, creditapp.ErrReferenceTaken
	}
	if err != nil {
		return domain.TopUp{}, fmt.Errorf("insert top-up: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return domain.TopUp{}, fmt.Errorf("commit top-up: %w", err)
	}
	return topUpFromRecord(created), nil
}

func (store *Store) DriverTopUps(ctx context.Context, driverID int, beforeID int64, limit int) ([]domain.TopUp, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbDriverID, err := pgutil.ToPositiveInt32(driverID, "driver id")
	if err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToPositiveInt32(limit, "limit")
	if err != nil {
		return nil, err
	}
	rows, err := store.queries.ListDriverCreditTopUps(ctx, databasepostgres.ListDriverCreditTopUpsParams{
		DriverID: dbDriverID,
		BeforeID: optionalID(beforeID),
		RowLimit: dbLimit,
	})
	if err != nil {
		return nil, fmt.Errorf("list driver top-ups: %w", err)
	}
	topUps := make([]domain.TopUp, 0, len(rows))
	for _, row := range rows {
		topUps = append(topUps, topUpFromRecord(row))
	}
	return topUps, nil
}

func (store *Store) AdminTopUps(ctx context.Context, query creditapp.AdminTopUpQuery) ([]domain.TopUp, error) {
	return store.adminTopUps(ctx, 0, query)
}

func (store *Store) AdminTopUp(ctx context.Context, id int64) (domain.TopUp, error) {
	topUps, err := store.adminTopUps(ctx, id, creditapp.AdminTopUpQuery{Status: domain.TopUpAll, Limit: 1})
	if err != nil {
		return domain.TopUp{}, err
	}
	if len(topUps) == 0 {
		return domain.TopUp{}, domain.ErrTopUpNotFound
	}
	return topUps[0], nil
}

func (store *Store) adminTopUps(ctx context.Context, id int64, query creditapp.AdminTopUpQuery) ([]domain.TopUp, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	dbLimit, err := pgutil.ToPositiveInt32(query.Limit, "limit")
	if err != nil {
		return nil, err
	}
	rows, err := store.queries.ListAdminCreditTopUps(ctx, databasepostgres.ListAdminCreditTopUpsParams{
		TopUpID:  optionalID(id),
		Status:   string(query.Status),
		BeforeID: optionalID(query.BeforeID),
		Search:   searchPattern(query.Search),
		RowLimit: dbLimit,
	})
	if err != nil {
		return nil, fmt.Errorf("list top-ups for review: %w", err)
	}
	topUps := make([]domain.TopUp, 0, len(rows))
	for _, row := range rows {
		topUp := topUpFromRecord(databasepostgres.CreditTopUp{
			ID:               row.ID,
			Reference:        row.Reference,
			DriverID:         row.DriverID,
			Amount:           row.Amount,
			PaymentMethod:    row.PaymentMethod,
			PayerReference:   row.PayerReference,
			ProofStorageKey:  row.ProofStorageKey,
			ProofContentType: row.ProofContentType,
			Status:           row.Status,
			RejectionReason:  row.RejectionReason,
			ReviewedAt:       row.ReviewedAt,
			CreatedAt:        row.CreatedAt,
		})
		topUp.DriverName = row.DriverName
		topUp.DriverPhone = row.DriverPhone
		topUp.DriverBalance = row.DriverBalance
		topUp.ReviewerName = row.ReviewerName
		topUps = append(topUps, topUp)
	}
	return topUps, nil
}

func (store *Store) ReviewTopUp(
	ctx context.Context,
	id int64,
	adminID int,
	decision domain.TopUpDecision,
	at time.Time,
) error {
	if err := store.validate(); err != nil {
		return err
	}
	dbAdminID, err := pgutil.ToPositiveInt32(adminID, "admin id")
	if err != nil {
		return err
	}
	transaction, err := store.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin top-up review transaction: %w", err)
	}
	defer platformdatabase.Rollback(ctx, transaction)
	queries := store.queries.WithTx(transaction)

	record, err := queries.LockCreditTopUp(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return domain.ErrTopUpNotFound
	}
	if err != nil {
		return fmt.Errorf("lock top-up: %w", err)
	}
	topUp := topUpFromRecord(record)
	if topUp.Status != domain.TopUpPending {
		return domain.ErrTopUpAlreadyReviewed
	}
	if err := queries.ReviewCreditTopUp(ctx, databasepostgres.ReviewCreditTopUpParams{
		Status:          string(decision.Status),
		RejectionReason: decision.Reason,
		ReviewedBy:      pgtype.Int4{Int32: dbAdminID, Valid: true},
		ReviewedAt:      pgutil.ToTimestamptz(at),
		ID:              id,
	}); err != nil {
		return fmt.Errorf("record top-up review: %w", err)
	}
	if decision.Status == domain.TopUpApproved {
		if _, err := ApplyEntry(ctx, queries, domain.TopUpEntry(topUp.DriverID, topUp.ID, topUp.Amount)); err != nil {
			return fmt.Errorf("add top-up credits: %w", err)
		}
	}
	title, body := domain.TopUpReviewNotice(topUp, decision)
	if err := queries.NotifyDriverCreditTopUpReviewed(ctx, databasepostgres.NotifyDriverCreditTopUpReviewedParams{
		UserID: record.DriverID,
		Title:  title,
		Body:   body,
	}); err != nil {
		return fmt.Errorf("notify driver of top-up review: %w", err)
	}
	if err := transaction.Commit(ctx); err != nil {
		return fmt.Errorf("commit top-up review: %w", err)
	}
	return nil
}

func topUpFromRecord(record databasepostgres.CreditTopUp) domain.TopUp {
	topUp := domain.TopUp{
		ID:               record.ID,
		Reference:        record.Reference,
		DriverID:         int(record.DriverID),
		Amount:           record.Amount,
		PaymentMethod:    domain.PaymentMethod(record.PaymentMethod),
		PayerReference:   record.PayerReference,
		ProofStorageKey:  record.ProofStorageKey,
		ProofContentType: record.ProofContentType,
		Status:           domain.TopUpStatus(record.Status),
		RejectionReason:  record.RejectionReason,
	}
	if record.ReviewedAt.Valid {
		reviewedAt := record.ReviewedAt.Time
		topUp.ReviewedAt = &reviewedAt
	}
	if record.CreatedAt.Valid {
		topUp.CreatedAt = record.CreatedAt.Time
	}
	return topUp
}

func optionalID(id int64) pgtype.Int8 {
	if id <= 0 {
		return pgtype.Int8{}
	}
	return pgtype.Int8{Int64: id, Valid: true}
}

func searchPattern(search string) string {
	search = strings.Join(strings.Fields(search), " ")
	if search == "" {
		return ""
	}
	escaped := strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(search)
	return "%" + escaped + "%"
}
