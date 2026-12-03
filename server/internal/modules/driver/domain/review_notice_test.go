package domain

import (
	"strings"
	"testing"
)

func TestReviewNoticeNamesTheDocumentAndTheOutcome(t *testing.T) {
	title, body := ReviewNotice(VehicleInsurance, Approved)
	if title != "Document approved" || body != "Your vehicle insurance was approved." {
		t.Fatalf("approved notice = %q, %q", title, body)
	}

	title, body = ReviewNotice(GovernmentID, Rejected)
	if title != "Document needs attention" || !strings.Contains(body, "government ID was not approved") ||
		!strings.Contains(body, "Upload") {
		t.Fatalf("rejected notice = %q, %q", title, body)
	}

	if label := Type("unknown").Label(); label != "document" {
		t.Fatalf("unknown label = %q", label)
	}
}
