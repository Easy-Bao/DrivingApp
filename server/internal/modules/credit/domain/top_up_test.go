package domain

import (
	"errors"
	"regexp"
	"strings"
	"testing"
)

func TestNewTopUpRequestChecksAmountAndReference(t *testing.T) {
	t.Parallel()

	request, err := NewTopUpRequest(7, 200, "  REF   12 34 ")
	if err != nil || request.Amount != 200 || request.PayerReference != "REF 12 34" {
		t.Fatalf("NewTopUpRequest() = %+v, %v", request, err)
	}
	for _, amount := range []int64{0, MinTopUpAmount - 1, MaxTopUpAmount + 1} {
		if _, err := NewTopUpRequest(7, amount, ""); !errors.Is(err, ErrInvalidTopUpAmount) {
			t.Errorf("amount %d error = %v, want ErrInvalidTopUpAmount", amount, err)
		}
	}
	if _, err := NewTopUpRequest(7, 100, strings.Repeat("x", MaxPayerReferenceLength+1)); !errors.Is(err, ErrInvalidPayerReference) {
		t.Errorf("long payer reference error = %v", err)
	}
	if _, err := NewTopUpRequest(0, 100, ""); !errors.Is(err, ErrInvalidEntry) {
		t.Errorf("missing driver error = %v", err)
	}
}

func TestPriceTopUpAddsCommissionToTheBasePrice(t *testing.T) {
	t.Parallel()

	tests := []struct {
		credits int64
		want    TopUpPrice
	}{
		{credits: MinTopUpAmount, want: TopUpPrice{BaseAmount: 3_500, CommissionAmount: 700, TotalAmount: 4_200}},
		{credits: 100, want: TopUpPrice{BaseAmount: 7_000, CommissionAmount: 1_400, TotalAmount: 8_400}},
		{credits: MaxTopUpAmount, want: TopUpPrice{BaseAmount: 350_000, CommissionAmount: 70_000, TotalAmount: 420_000}},
	}
	for _, test := range tests {
		if got := PriceTopUp(test.credits); got != test.want {
			t.Errorf("PriceTopUp(%d) = %+v, want %+v", test.credits, got, test.want)
		}
	}
}

func TestRejectTopUpNeedsAShortReason(t *testing.T) {
	t.Parallel()

	if _, err := RejectTopUp("   "); !errors.Is(err, ErrRejectionReasonRequired) {
		t.Fatalf("blank reason error = %v", err)
	}
	if _, err := RejectTopUp(strings.Repeat("a", MaxRejectionReasonLength+1)); !errors.Is(err, ErrRejectionReasonTooLong) {
		t.Fatalf("long reason error = %v", err)
	}
	decision, err := RejectTopUp(" Amount does not match ")
	if err != nil || decision.Status != TopUpRejected || decision.Reason != "Amount does not match" {
		t.Fatalf("RejectTopUp() = %+v, %v", decision, err)
	}
}

func TestTopUpReferencesAreReadable(t *testing.T) {
	t.Parallel()

	format := regexp.MustCompile(`^TU-[2-9A-HJ-NP-Z]{8}$`)
	seen := make(map[string]bool)
	for range 200 {
		reference, err := NewTopUpReference()
		if err != nil {
			t.Fatal(err)
		}
		if !format.MatchString(reference) {
			t.Fatalf("reference %q does not match the stored format", reference)
		}
		seen[reference] = true
	}
	if len(seen) < 199 {
		t.Fatalf("only %d distinct references in 200", len(seen))
	}
}

func TestTopUpEntryCreditsTheDriverOnce(t *testing.T) {
	t.Parallel()

	entry := TopUpEntry(7, 42, 300)
	if err := entry.Validate(); err != nil {
		t.Fatal(err)
	}
	if entry.Amount != 300 || entry.Kind != EntryTopUp || entry.IdempotencyKey != "top-up:42" {
		t.Fatalf("entry = %+v", entry)
	}
	other := TopUpEntry(7, 43, 300)
	if entry.SameAs(other) {
		t.Fatal("entries for different top-ups must differ")
	}
}

func TestTopUpReviewNoticeNamesTheReference(t *testing.T) {
	t.Parallel()

	topUp := TopUp{Reference: "TU-ABCD2345", Amount: 250}
	title, body := TopUpReviewNotice(topUp, ApproveTopUp())
	if title != "Top up approved" || body != "250 credits were added for top up TU-ABCD2345." {
		t.Fatalf("approved notice = %q, %q", title, body)
	}
	rejected, _ := RejectTopUp("Screenshot is unreadable")
	title, body = TopUpReviewNotice(topUp, rejected)
	if title != "Top up not approved" || !strings.Contains(body, "TU-ABCD2345") || !strings.Contains(body, "unreadable") {
		t.Fatalf("rejected notice = %q, %q", title, body)
	}
}

func TestPaymentDetailsInputRequiresEveryField(t *testing.T) {
	t.Parallel()

	input, err := NewPaymentDetailsInput(" BDO ", " Drive  Ops ", " 0012 3456 ")
	if err != nil || input.BankName != "BDO" || input.AccountName != "Drive Ops" || input.AccountNumber != "0012 3456" {
		t.Fatalf("NewPaymentDetailsInput() = %+v, %v", input, err)
	}
	if _, err := NewPaymentDetailsInput("BDO", "", "1"); !errors.Is(err, ErrInvalidPaymentDetails) {
		t.Fatalf("missing account name error = %v", err)
	}
}

func TestParseTopUpStatusFilterDefaultsToPending(t *testing.T) {
	t.Parallel()

	if status, err := ParseTopUpStatusFilter(""); err != nil || status != TopUpPending {
		t.Fatalf("empty filter = %q, %v", status, err)
	}
	if _, err := ParseTopUpStatusFilter("paid"); !errors.Is(err, ErrInvalidTopUpStatus) {
		t.Fatalf("unknown filter error = %v", err)
	}
}
