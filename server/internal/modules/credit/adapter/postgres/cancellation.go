package postgres

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5"
)

func SettleCancellation(
	ctx context.Context,
	queries *databasepostgres.Queries,
	cancellation domain.Cancellation,
) error {
	if queries == nil {
		return errors.New("credit ledger queries are required")
	}
	if cancellation.PenalizesDriver() {
		entry := domain.CancellationPenaltyEntry(cancellation.DriverID, cancellation.RideID)
		if _, err := ApplyEntry(ctx, queries, entry); err != nil {
			return fmt.Errorf("charge cancellation penalty: %w", err)
		}
	}
	if cancellation.RefundsBookingFee() {
		if err := refundCharge(ctx, queries, domain.BookingFeeKey(cancellation.RideID), domain.BookingFeeRefundEntry); err != nil {
			return fmt.Errorf("refund booking fee: %w", err)
		}
	}
	return nil
}

func SettleCancellationReview(
	ctx context.Context,
	queries *databasepostgres.Queries,
	rideID int,
	responsibility string,
) error {
	if queries == nil {
		return errors.New("credit ledger queries are required")
	}
	if domain.WaivesPenalty(responsibility) {
		if err := refundCharge(ctx, queries, domain.CancellationPenaltyKey(rideID), domain.PenaltyRefundEntry); err != nil {
			return fmt.Errorf("return cancellation penalty: %w", err)
		}
	}
	if domain.RefundsBookingFee(responsibility) {
		if err := refundCharge(ctx, queries, domain.BookingFeeKey(rideID), domain.BookingFeeRefundEntry); err != nil {
			return fmt.Errorf("refund booking fee: %w", err)
		}
	}
	return nil
}

func refundCharge(
	ctx context.Context,
	queries *databasepostgres.Queries,
	chargeKey string,
	refundOf func(domain.Entry) (domain.Entry, bool),
) error {
	record, err := queries.GetDriverCreditEntryByKey(ctx, chargeKey)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil
	}
	if err != nil {
		return fmt.Errorf("find credit charge: %w", err)
	}
	refund, ok := refundOf(entryFromRecord(record))
	if !ok {
		return nil
	}
	_, err = ApplyEntry(ctx, queries, refund)
	return err
}
