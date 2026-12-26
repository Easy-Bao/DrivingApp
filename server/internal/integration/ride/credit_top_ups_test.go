//go:build integration

package ride_test

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"

	creditpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/adapter/postgres"
	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
)

func newCreditStore(t *testing.T, fixture *postgresRideFixture) *creditpostgres.Store {
	t.Helper()
	store, err := creditpostgres.NewStore(fixture.pool)
	if err != nil {
		t.Fatalf("create credit store: %v", err)
	}
	return store
}

func createTopUp(
	t *testing.T,
	ctx context.Context,
	store *creditpostgres.Store,
	driverID int,
	reference string,
	amount int64,
) (creditdomain.TopUp, error) {
	t.Helper()
	request, err := creditdomain.NewTopUpRequest(driverID, amount, "BDO-1")
	if err != nil {
		t.Fatalf("build top-up request: %v", err)
	}
	return store.CreateTopUp(ctx, creditapp.NewTopUp{
		Request:   request,
		Reference: reference,
		Proof:     creditapp.StoredImage{StorageKey: "proof-" + reference, ContentType: "image/png"},
	})
}

func TestApprovedTopUpAddsCreditsOnce(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const adminID = 141
	const driverID = 241
	fixture.seedPassenger(t, ctx, adminID)
	fixture.seedDriver(t, ctx, driverID)
	store := newCreditStore(t, fixture)

	topUp, err := createTopUp(t, ctx, store, driverID, "TU-APPRAVE2", 200)
	if err != nil {
		t.Fatalf("create top-up: %v", err)
	}
	if topUp.Status != creditdomain.TopUpPending {
		t.Fatalf("new top-up status = %q", topUp.Status)
	}
	if topUp.PriceAmount != 16_800 || topUp.CommissionAmount != 2_800 {
		t.Fatalf("new top-up price = (%d, %d), want (16800, 2800)", topUp.PriceAmount, topUp.CommissionAmount)
	}

	var wait sync.WaitGroup
	results := make([]error, 2)
	for index := range results {
		wait.Go(func() {
			results[index] = store.ReviewTopUp(ctx, topUp.ID, adminID, creditdomain.ApproveTopUp(), time.Now().UTC())
		})
	}
	wait.Wait()
	successes := 0
	for _, err := range results {
		switch {
		case err == nil:
			successes++
		case !errors.Is(err, creditdomain.ErrTopUpAlreadyReviewed):
			t.Fatalf("concurrent approval error = %v", err)
		}
	}
	if successes != 1 {
		t.Fatalf("approvals succeeded %d times, want 1", successes)
	}

	assertDriverCredits(t, ctx, fixture, driverID, 300)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries
WHERE kind = 'top_up' AND amount = 200 AND balance_after = 300 AND top_up_id = $1`, topUp.ID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM notifications
WHERE user_id = $1 AND type = 'credit_top_up' AND body LIKE '%TU-APPRAVE2%'`, driverID, 1)

	reviewed, err := store.AdminTopUp(ctx, topUp.ID)
	if err != nil {
		t.Fatalf("load reviewed top-up: %v", err)
	}
	if reviewed.Status != creditdomain.TopUpApproved || reviewed.ReviewedAt == nil || reviewed.DriverBalance != 300 {
		t.Fatalf("reviewed top-up = %+v", reviewed)
	}
	entries, err := store.Entries(ctx, driverID, 0, 5)
	if err != nil {
		t.Fatalf("list entries: %v", err)
	}
	if len(entries) == 0 || entries[0].TopUpReference != "TU-APPRAVE2" {
		t.Fatalf("latest entry = %+v", entries)
	}
}

func TestRejectedTopUpLeavesCreditsAndExplains(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const adminID = 142
	const driverID = 242
	fixture.seedPassenger(t, ctx, adminID)
	fixture.seedDriver(t, ctx, driverID)
	store := newCreditStore(t, fixture)

	topUp, err := createTopUp(t, ctx, store, driverID, "TU-REJECT22", 100)
	if err != nil {
		t.Fatalf("create top-up: %v", err)
	}
	decision, _ := creditdomain.RejectTopUp("Screenshot is unreadable")
	if err := store.ReviewTopUp(ctx, topUp.ID, adminID, decision, time.Now().UTC()); err != nil {
		t.Fatalf("reject top-up: %v", err)
	}
	if err := store.ReviewTopUp(ctx, topUp.ID, adminID, creditdomain.ApproveTopUp(), time.Now().UTC()); !errors.Is(err, creditdomain.ErrTopUpAlreadyReviewed) {
		t.Fatalf("approve after rejection error = %v", err)
	}

	assertDriverCredits(t, ctx, fixture, driverID, 100)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM credit_top_ups
WHERE id = $1 AND status = 'rejected' AND rejection_reason = 'Screenshot is unreadable'`, topUp.ID, 1)
	assertRowCount(t, ctx, fixture.pool, `
SELECT count(*) FROM driver_credit_entries WHERE driver_id = $1 AND kind = 'top_up'`, driverID, 0)
}

func TestDriverPendingTopUpsAreLimited(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const driverID = 243
	fixture.seedDriver(t, ctx, driverID)
	store := newCreditStore(t, fixture)

	for _, reference := range []string{"TU-PENDANG2", "TU-PENDBNG2", "TU-PENDCNG2"} {
		if _, err := createTopUp(t, ctx, store, driverID, reference, 50); err != nil {
			t.Fatalf("create %s: %v", reference, err)
		}
	}
	if _, err := createTopUp(t, ctx, store, driverID, "TU-PENDDNG2", 50); !errors.Is(err, creditdomain.ErrTooManyPendingTopUps) {
		t.Fatalf("fourth pending top-up error = %v", err)
	}
	fixture.seedDriver(t, ctx, 244)
	if _, err := createTopUp(t, ctx, store, 244, "TU-PENDANG2", 50); !errors.Is(err, creditapp.ErrReferenceTaken) {
		t.Fatalf("reused reference error = %v, want ErrReferenceTaken", err)
	}
}

func TestPaymentDetailsNeedAQRCodeAndReportTheReplacedOne(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	const adminID = 145
	fixture.seedPassenger(t, ctx, adminID)
	store := newCreditStore(t, fixture)
	input, err := creditdomain.NewPaymentDetailsInput("BDO", "Drive Ops", "0012 3456")
	if err != nil {
		t.Fatal(err)
	}

	if _, err := store.SavePaymentDetails(ctx, input, nil, adminID, time.Now().UTC()); !errors.Is(err, creditdomain.ErrPaymentQRCodeRequired) {
		t.Fatalf("save without QR error = %v", err)
	}
	if _, err := store.PaymentDetails(ctx); !errors.Is(err, creditdomain.ErrPaymentDetailsMissing) {
		t.Fatalf("missing details error = %v", err)
	}
	first := &creditapp.StoredImage{StorageKey: "qr-1", ContentType: "image/png"}
	if replaced, err := store.SavePaymentDetails(ctx, input, first, adminID, time.Now().UTC()); err != nil || replaced != "" {
		t.Fatalf("first save = %q, %v", replaced, err)
	}
	if replaced, err := store.SavePaymentDetails(ctx, input, nil, adminID, time.Now().UTC()); err != nil || replaced != "" {
		t.Fatalf("save keeping QR = %q, %v", replaced, err)
	}
	second := &creditapp.StoredImage{StorageKey: "qr-2", ContentType: "image/jpeg"}
	if replaced, err := store.SavePaymentDetails(ctx, input, second, adminID, time.Now().UTC()); err != nil || replaced != "qr-1" {
		t.Fatalf("replace QR = %q, %v", replaced, err)
	}
	details, err := store.PaymentDetails(ctx)
	if err != nil || details.QRStorageKey != "qr-2" || details.AccountNumber != "0012 3456" {
		t.Fatalf("details = %+v, %v", details, err)
	}
}
