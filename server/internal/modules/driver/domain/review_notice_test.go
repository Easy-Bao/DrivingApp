package domain

import (
	"slices"
	"strings"
	"testing"
	"time"
)

func TestReviewNoticeNamesTheDocumentAndTheOutcome(t *testing.T) {
	title, body := ReviewNotice(FacePhoto, Approved, "")
	if title != "Document approved" || body != "Your face photo was approved." {
		t.Fatalf("approved notice = %q, %q", title, body)
	}

	title, body = ReviewNotice(VehicleRegistration, Rejected, " Plate number is blurry. ")
	if title != "Document needs attention" ||
		body != "Your vehicle papers were not approved. Reason: Plate number is blurry. Upload a clear, current copy from Documents." {
		t.Fatalf("rejected notice = %q, %q", title, body)
	}

	if label := Type("unknown").Label(); label != "document" {
		t.Fatalf("unknown label = %q", label)
	}
}

func TestRequiredDocumentsAreLicensePapersAndPhotos(t *testing.T) {
	required := RequiredTypes()
	if !slices.Equal(required, []Type{DriverLicense, VehicleRegistration, VehiclePhoto, FacePhoto}) {
		t.Fatalf("required = %v", required)
	}
	for _, retired := range []string{"vehicle_insurance", "government_id"} {
		if _, err := ParseType(retired); err == nil {
			t.Fatalf("%s should no longer be accepted", retired)
		}
	}
	for _, photo := range []Type{VehiclePhoto, FacePhoto} {
		if photo.Accepts("application/pdf") || !photo.Accepts("image/jpeg") {
			t.Fatalf("%s must be a picture", photo)
		}
	}
	if !VehicleRegistration.Accepts("application/pdf") {
		t.Fatal("papers may be a PDF")
	}
}

func TestReviewDecisionNeedsAReasonToRejectAndAFutureExpiryToApprove(t *testing.T) {
	today := time.Date(2026, 12, 15, 9, 0, 0, 0, time.UTC)

	if _, err := NewReviewDecision("rejected", "  ", "", today); err != ErrRejectionReasonRequired {
		t.Fatalf("blank reason err = %v", err)
	}
	if _, err := NewReviewDecision("rejected", strings.Repeat("x", 501), "", today); err != ErrRejectionReasonTooLong {
		t.Fatalf("long reason err = %v", err)
	}
	rejected, err := NewReviewDecision("rejected", " Blurry photo ", "2027-01-01", today)
	if err != nil || rejected.Reason != "Blurry photo" || rejected.ExpiresOn != nil {
		t.Fatalf("rejected = %+v, %v", rejected, err)
	}

	if _, err := NewReviewDecision("approved", "", "31/01/2027", today); err != ErrInvalidExpiryDate {
		t.Fatalf("bad date err = %v", err)
	}
	if _, err := NewReviewDecision("approved", "", "2026-12-14", today); err != ErrExpiryDateInPast {
		t.Fatalf("past date err = %v", err)
	}
	approved, err := NewReviewDecision("approved", "ignored", "2026-12-15", today)
	if err != nil || approved.Reason != "" || approved.ExpiresOn == nil || approved.ExpiresOn.Format(time.DateOnly) != "2026-12-15" {
		t.Fatalf("approved = %+v, %v", approved, err)
	}
	if _, err := NewReviewDecision("pending", "", "", today); err == nil {
		t.Fatal("pending is not a review outcome")
	}
}

func TestExpiryNoticeUsesTheRightTense(t *testing.T) {
	today := time.Date(2026, 12, 15, 0, 0, 0, 0, time.UTC)

	title, body := ExpiryNotice(DriverLicense, time.Date(2027, 1, 2, 0, 0, 0, 0, time.UTC), today)
	if title != "Renew your driver license" || body != "Your driver license expires on Jan 2, 2027. Upload a current copy from Documents." {
		t.Fatalf("license notice = %q, %q", title, body)
	}
	_, body = ExpiryNotice(VehicleRegistration, time.Date(2027, 1, 2, 0, 0, 0, 0, time.UTC), today)
	if body != "Your vehicle papers expire on Jan 2, 2027. Upload a current copy from Documents." {
		t.Fatalf("papers notice = %q", body)
	}
	_, body = ExpiryNotice(VehicleRegistration, time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC), today)
	if body != "Your vehicle papers expired on Dec 1, 2026. Upload a current copy from Documents." {
		t.Fatalf("expired notice = %q", body)
	}
}
