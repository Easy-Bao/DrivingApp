package domain

import (
	"strings"
	"testing"
)

func TestReviewNoticeNamesTheDocumentAndTheOutcome(t *testing.T) {
	title, body := ReviewNotice(FacePhoto, Approved)
	if title != "Document approved" || body != "Your face photo was approved." {
		t.Fatalf("approved notice = %q, %q", title, body)
	}

	title, body = ReviewNotice(VehicleRegistration, Rejected)
	if title != "Document needs attention" || !strings.Contains(body, "vehicle papers was not approved") ||
		!strings.Contains(body, "Upload") {
		t.Fatalf("rejected notice = %q, %q", title, body)
	}

	if label := Type("unknown").Label(); label != "document" {
		t.Fatalf("unknown label = %q", label)
	}
}

func TestRequiredDocumentsAreLicensePapersAndFacePhoto(t *testing.T) {
	required := RequiredTypes()
	if len(required) != 3 || required[0] != DriverLicense || required[1] != VehicleRegistration || required[2] != FacePhoto {
		t.Fatalf("required = %v", required)
	}
	for _, retired := range []string{"vehicle_insurance", "government_id"} {
		if _, err := ParseType(retired); err == nil {
			t.Fatalf("%s should no longer be accepted", retired)
		}
	}
	if FacePhoto.Accepts("application/pdf") || !FacePhoto.Accepts("image/jpeg") || !VehicleRegistration.Accepts("application/pdf") {
		t.Fatal("a face photo must be a picture while papers may be a PDF")
	}
}
