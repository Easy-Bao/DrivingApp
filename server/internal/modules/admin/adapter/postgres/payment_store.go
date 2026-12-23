package postgres

import (
	"context"
	"errors"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.PaymentStore = (*StatsReader)(nil)

func (reader *StatsReader) Settlements(
	ctx context.Context,
	view domain.SettlementView,
	settlementID int,
	query domain.ListQuery,
	limit int,
) ([]domain.Settlement, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	params := databasepostgres.ListAdminSettlementsParams{
		View:     string(view),
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.PaymentListLimit+1),
	}
	if settlementID > 0 {
		dbSettlementID, err := pgutil.ToPositiveInt32(settlementID, "settlement id")
		if err != nil {
			return []domain.Settlement{}, nil
		}
		params.SettlementID = pgtype.Int4{Int32: dbSettlementID, Valid: true}
	}
	rows, err := reader.queries.ListAdminSettlements(ctx, params)
	if err != nil {
		return nil, fmt.Errorf("read settlements: %w", err)
	}
	settlements := make([]domain.Settlement, 0, len(rows))
	for _, row := range rows {
		settlements = append(settlements, domain.Settlement{
			ID:                 int(row.ID),
			RideID:             int(row.RideID),
			Reference:          row.BookingReference,
			RideStatus:         row.RideStatus,
			GrossFare:          row.GrossFare,
			CommissionBps:      int(row.CommissionBps),
			CommissionAmount:   row.CommissionAmount,
			DriverPayoutAmount: row.DriverPayoutAmount,
			PaymentStatus:      row.PaymentStatus,
			CashOutcome:        row.CashOutcome,
			CashReceived:       row.CashReceivedAmount,
			CashChange:         row.CashChangeAmount,
			SettledAt:          pgutil.OptionalTime(row.SettledAt),
			CreatedAt:          row.CreatedAt.Time,
			CompletedAt:        pgutil.OptionalTime(row.CompletedAt),
			Driver:             domain.TripParty{ID: int(row.DriverID), Name: row.DriverName, Phone: row.DriverPhone},
			PlateNumber:        row.PlateNumber,
			Passenger:          domain.TripParty{Name: row.PassengerName, Phone: row.PassengerPhone},
			Pickup:             row.PickupName,
			Dropoff:            row.DropoffName,
			Resolution:         row.Resolution,
			ResolutionNote:     row.ResolutionNote,
			ReviewedAt:         pgutil.OptionalTime(row.ReviewedAt),
			ReviewerName:       row.ReviewerName,
		})
	}
	return settlements, nil
}

func (reader *StatsReader) ResolveSettlement(
	ctx context.Context,
	settlementID int,
	adminID int,
	resolution string,
	note string,
	at time.Time,
) error {
	if err := reader.validate(); err != nil {
		return err
	}
	dbSettlementID, err := pgutil.ToPositiveInt32(settlementID, "settlement id")
	if err != nil {
		return domain.ErrSettlementNotFound
	}
	reviewedBy, err := optionalAdminID(adminID)
	if err != nil {
		return err
	}
	_, err = reader.queries.ResolveSettlement(ctx, databasepostgres.ResolveSettlementParams{
		Resolution:   resolution,
		Note:         note,
		ReviewedBy:   reviewedBy,
		ReviewedAt:   pgutil.ToTimestamptz(at),
		SettlementID: dbSettlementID,
	})
	if err == nil {
		return nil
	}
	if !errors.Is(err, pgx.ErrNoRows) {
		return fmt.Errorf("record settlement resolution: %w", err)
	}
	exists, existsErr := reader.queries.SettlementExists(ctx, dbSettlementID)
	if existsErr != nil {
		return fmt.Errorf("check settlement: %w", existsErr)
	}
	if !exists {
		return domain.ErrSettlementNotFound
	}
	return domain.ErrSettlementNotResolvable
}

func (reader *StatsReader) WalletLedger(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.WalletLedgerEntry, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminWalletLedger(ctx, databasepostgres.ListAdminWalletLedgerParams{
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.PaymentListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read wallet ledger: %w", err)
	}
	entries := make([]domain.WalletLedgerEntry, 0, len(rows))
	for _, row := range rows {
		entries = append(entries, domain.WalletLedgerEntry{
			ID:               int(row.ID),
			DriverID:         int(row.DriverID),
			DriverName:       row.DriverName,
			RideID:           int(row.RideID),
			Reference:        row.BookingReference,
			Amount:           row.Amount,
			CommissionAmount: row.CommissionAmount,
			Kind:             row.Kind,
			CreatedAt:        row.CreatedAt.Time,
		})
	}
	return entries, nil
}

func (reader *StatsReader) DriverEarnings(
	ctx context.Context,
	query domain.ListQuery,
	limit int,
) ([]domain.DriverEarnings, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminDriverEarnings(ctx, databasepostgres.ListAdminDriverEarningsParams{
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.PaymentListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read driver earnings: %w", err)
	}
	earnings := make([]domain.DriverEarnings, 0, len(rows))
	for _, row := range rows {
		earnings = append(earnings, domain.DriverEarnings{
			DriverID:          int(row.ID),
			Name:              row.Name,
			Phone:             row.Phone,
			PlateNumber:       row.PlateNumber,
			AccountStatus:     row.AccountStatus,
			Balance:           row.Balance,
			BalanceUpdatedAt:  pgutil.OptionalTime(row.BalanceUpdatedAt),
			CompletedTrips:    row.CompletedTrips,
			PaidTrips:         row.PaidTrips,
			GrossPaid:         row.GrossPaid,
			CommissionPaid:    row.CommissionPaid,
			PayoutPaid:        row.PayoutPaid,
			UnconfirmedTrips:  row.UnconfirmedTrips,
			UnconfirmedAmount: row.UnconfirmedAmount,
			LastTripAt:        pgutil.OptionalTime(row.LastTripAt),
		})
	}
	return earnings, nil
}
