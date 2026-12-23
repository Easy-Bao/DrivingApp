package domain

import (
	"errors"
	"time"
)

var ErrApplicationNotFound = errors.New("driver application not found")

type ApplicationStatus string

const (
	ApplicationIncomplete    ApplicationStatus = "incomplete"
	ApplicationPendingReview ApplicationStatus = "pending_review"
	ApplicationNeedsReupload ApplicationStatus = "needs_reupload"
	ApplicationApproved      ApplicationStatus = "approved"
)

var RequiredDriverDocuments = []string{"driver_license", "vehicle_registration", "vehicle_photo", "face_photo"}

type ApplicationDocument struct {
	ID          int
	Type        string
	Status      string
	ContentType string
	SubmittedAt time.Time
	Reason      string
	ExpiresOn   *time.Time
}

type DriverApplication struct {
	DriverID      int
	Name          string
	Email         string
	Phone         string
	VehicleType   string
	PlateNumber   string
	Verified      bool
	AccountStatus string
	AppliedAt     time.Time
	Documents     []ApplicationDocument
}

func (application DriverApplication) Status() ApplicationStatus {
	if application.Verified {
		return ApplicationApproved
	}
	latest := make(map[string]string, len(application.Documents))
	for _, document := range application.Documents {
		latest[document.Type] = document.Status
	}
	missing := false
	approved := 0
	for _, required := range RequiredDriverDocuments {
		switch latest[required] {
		case "rejected":
			return ApplicationNeedsReupload
		case "":
			missing = true
		case "approved":
			approved++
		}
	}
	if missing {
		return ApplicationIncomplete
	}
	if approved == len(RequiredDriverDocuments) {
		return ApplicationApproved
	}
	return ApplicationPendingReview
}
