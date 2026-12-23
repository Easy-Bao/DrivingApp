package domain

import "testing"

func TestApplicationStatusFollowsTheLatestRequiredDocuments(t *testing.T) {
	docs := func(statuses ...string) []ApplicationDocument {
		documents := make([]ApplicationDocument, 0, len(statuses))
		for index, status := range statuses {
			documents = append(documents, ApplicationDocument{Type: RequiredDriverDocuments[index], Status: status})
		}
		return documents
	}
	for _, test := range []struct {
		name        string
		application DriverApplication
		want        ApplicationStatus
	}{
		{"verified", DriverApplication{Verified: true, Documents: docs("pending")}, ApplicationApproved},
		{"nothing uploaded", DriverApplication{}, ApplicationIncomplete},
		{"missing face photo", DriverApplication{Documents: docs("pending", "approved", "approved")}, ApplicationIncomplete},
		{"rejection wins", DriverApplication{Documents: docs("approved", "rejected")}, ApplicationNeedsReupload},
		{"ready to review", DriverApplication{Documents: docs("pending", "approved", "approved", "pending")}, ApplicationPendingReview},
		{"all approved", DriverApplication{Documents: docs("approved", "approved", "approved", "approved")}, ApplicationApproved},
	} {
		if got := test.application.Status(); got != test.want {
			t.Errorf("%s: status = %s, want %s", test.name, got, test.want)
		}
	}
}
