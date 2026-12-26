package postgres

import (
	"testing"
	"time"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

func TestNewStoreRequiresPool(t *testing.T) {
	t.Parallel()

	if store, err := NewStore(nil); err == nil || store != nil {
		t.Fatalf("NewStore(nil) = (%v, %v), want (nil, error)", store, err)
	}
}

func TestUninitializedStoreFailsClosedAcrossMethods(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 9, 10, 12, 0, 0, 0, time.UTC)
	cases := map[string]*Store{
		"nil receiver": nil,
		"zero value":   {},
	}
	for name, store := range cases {
		t.Run(name, func(t *testing.T) {
			t.Parallel()

			if _, err := store.Balance(t.Context(), 1); err == nil {
				t.Fatal("Balance() error = nil, want error")
			}
			if _, err := store.Entries(t.Context(), 1, 0, 10); err == nil {
				t.Fatal("Entries() error = nil, want error")
			}
			if _, err := store.PaymentDetails(t.Context()); err == nil {
				t.Fatal("PaymentDetails() error = nil, want error")
			}
			if _, err := store.SavePaymentDetails(t.Context(), domain.PaymentDetailsInput{
				BankName:      "BDO",
				AccountName:   "Ops",
				AccountNumber: "1234",
			}, nil, 1, now); err == nil {
				t.Fatal("SavePaymentDetails() error = nil, want error")
			}
			if _, err := store.CreateTopUp(t.Context(), creditapp.NewTopUp{
				Request:   domain.TopUpRequest{DriverID: 1, Amount: 100},
				Reference: "TU-ABCDEFGH",
				Proof:     creditapp.StoredImage{StorageKey: "minio/v1/abc", ContentType: "image/png"},
			}); err == nil {
				t.Fatal("CreateTopUp() error = nil, want error")
			}
			if _, err := store.DriverTopUps(t.Context(), 1, 0, 10); err == nil {
				t.Fatal("DriverTopUps() error = nil, want error")
			}
			if _, err := store.AdminTopUps(t.Context(), creditapp.AdminTopUpQuery{Status: domain.TopUpPending, Limit: 10}); err == nil {
				t.Fatal("AdminTopUps() error = nil, want error")
			}
			if _, err := store.AdminTopUp(t.Context(), 1); err == nil {
				t.Fatal("AdminTopUp() error = nil, want error")
			}
			if err := store.ReviewTopUp(t.Context(), 1, 2, domain.ApproveTopUp(), now); err == nil {
				t.Fatal("ReviewTopUp() error = nil, want error")
			}
		})
	}
}

func TestEntryFromRecordMapsOptionalFields(t *testing.T) {
	t.Parallel()

	createdAt := time.Date(2026, 9, 10, 8, 30, 0, 0, time.UTC)

	t.Run("with all optional fields populated", func(t *testing.T) {
		t.Parallel()

		entry := entryFromRecord(databasepostgres.DriverCreditEntry{
			ID:             42,
			DriverID:       7,
			Kind:           string(domain.EntryBookingFee),
			Amount:         -5,
			BalanceAfter:   95,
			RideID:         pgtype.Int4{Int32: 120, Valid: true},
			TopUpID:        pgtype.Int8{Int64: 88, Valid: true},
			IdempotencyKey: "ride:120:booking-fee",
			CreatedAt:      pgtype.Timestamptz{Time: createdAt, Valid: true},
		})
		if entry.ID != 42 || entry.DriverID != 7 || entry.Kind != domain.EntryBookingFee || entry.Amount != -5 || entry.BalanceAfter != 95 {
			t.Fatalf("entry = %+v", entry)
		}
		if entry.RideID == nil || *entry.RideID != 120 {
			t.Fatalf("RideID = %v, want 120", entry.RideID)
		}
		if entry.TopUpID == nil || *entry.TopUpID != 88 {
			t.Fatalf("TopUpID = %v, want 88", entry.TopUpID)
		}
		if !entry.CreatedAt.Equal(createdAt) {
			t.Fatalf("CreatedAt = %v, want %v", entry.CreatedAt, createdAt)
		}
	})

	t.Run("with null optional fields", func(t *testing.T) {
		t.Parallel()

		entry := entryFromRecord(databasepostgres.DriverCreditEntry{
			ID:             43,
			DriverID:       7,
			Kind:           string(domain.EntryWelcome),
			Amount:         100,
			BalanceAfter:   100,
			IdempotencyKey: "driver:7:welcome",
		})
		if entry.RideID != nil || entry.TopUpID != nil || !entry.CreatedAt.IsZero() {
			t.Fatalf("expected nil/zero optional fields, got RideID=%v TopUpID=%v CreatedAt=%v", entry.RideID, entry.TopUpID, entry.CreatedAt)
		}
	})
}

func TestTopUpFromRecordMapsOptionalTimestamps(t *testing.T) {
	t.Parallel()

	createdAt := time.Date(2026, 9, 10, 9, 0, 0, 0, time.UTC)
	reviewedAt := time.Date(2026, 9, 10, 9, 30, 0, 0, time.UTC)

	approved := topUpFromRecord(databasepostgres.CreditTopUp{
		ID:               15,
		Reference:        "TU-12345678",
		DriverID:         9,
		Amount:           500,
		PriceAmount:      42_000,
		CommissionAmount: 7_000,
		PaymentMethod:    string(domain.PaymentMethodBankQR),
		PayerReference:   "REF-9",
		ProofStorageKey:  "minio/v1/abc",
		ProofContentType: "image/jpeg",
		Status:           string(domain.TopUpApproved),
		ReviewedAt:       pgtype.Timestamptz{Time: reviewedAt, Valid: true},
		CreatedAt:        pgtype.Timestamptz{Time: createdAt, Valid: true},
	})
	if approved.ID != 15 || approved.DriverID != 9 || approved.Status != domain.TopUpApproved || approved.PaymentMethod != domain.PaymentMethodBankQR {
		t.Fatalf("topUp = %+v", approved)
	}
	if approved.PriceAmount != 42_000 || approved.CommissionAmount != 7_000 {
		t.Fatalf("price = (%d, %d), want (42000, 7000)", approved.PriceAmount, approved.CommissionAmount)
	}
	if approved.ReviewedAt == nil || !approved.ReviewedAt.Equal(reviewedAt) || !approved.CreatedAt.Equal(createdAt) {
		t.Fatalf("timestamps = (reviewed=%v, created=%v), want (%v, %v)", approved.ReviewedAt, approved.CreatedAt, reviewedAt, createdAt)
	}

	pending := topUpFromRecord(databasepostgres.CreditTopUp{
		ID:     16,
		Status: string(domain.TopUpPending),
	})
	if pending.ReviewedAt != nil || !pending.CreatedAt.IsZero() {
		t.Fatalf("pending timestamps = (reviewed=%v, created=%v), want (nil, zero)", pending.ReviewedAt, pending.CreatedAt)
	}
}
