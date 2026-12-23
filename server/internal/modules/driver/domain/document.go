package domain

import (
	"errors"
	"strings"
	"time"
)

type Status string

const (
	Pending  Status = "pending"
	Approved Status = "approved"
	Rejected Status = "rejected"
)

type Type string

const (
	DriverLicense       Type = "driver_license"
	VehicleRegistration Type = "vehicle_registration"
	VehiclePhoto        Type = "vehicle_photo"
	FacePhoto           Type = "face_photo"
	VehicleInsurance    Type = "vehicle_insurance"
	GovernmentID        Type = "government_id"
)

var (
	ErrInvalidDocumentType    = errors.New("invalid driver document type")
	ErrInvalidDocument        = errors.New("invalid driver document")
	ErrUnsupportedContentType = errors.New("unsupported driver document content type")
	ErrDocumentNotFound       = errors.New("driver document not found")
	ErrDocumentFinalized      = errors.New("driver document review is finalized")
	ErrUnreadablePhoto        = errors.New("driver document photo is damaged, cut off or too small")
	ErrDocumentReused         = errors.New("driver document was already submitted as another type")
	ErrDocumentLocked         = errors.New("approved document of a verified driver cannot be replaced")
	ErrDocumentCorrupt        = errors.New("driver document content failed integrity validation")
)

func RequiredTypes() []Type {
	return []Type{DriverLicense, VehicleRegistration, VehiclePhoto, FacePhoto}
}

func RequiredTypeNames() []string {
	required := RequiredTypes()
	names := make([]string, 0, len(required))
	for _, documentType := range required {
		names = append(names, string(documentType))
	}
	return names
}

func ParseType(value string) (Type, error) {
	documentType := Type(strings.TrimSpace(value))
	switch documentType {
	case DriverLicense, VehicleRegistration, VehiclePhoto, FacePhoto:
		return documentType, nil
	default:
		return "", ErrInvalidDocumentType
	}
}

func (documentType Type) Accepts(contentType string) bool {
	if documentType == FacePhoto || documentType == VehiclePhoto {
		return contentType == "image/jpeg" || contentType == "image/png"
	}
	return true
}

func ParseReviewStatus(value string) (Status, error) {
	status := Status(strings.TrimSpace(value))
	if status != Approved && status != Rejected {
		return "", ErrInvalidDocument
	}
	return status, nil
}

type Document struct {
	ID             int
	DriverID       int
	Type           Type
	StorageKey     string
	Status         Status
	ContentType    string
	SizeBytes      int64
	ChecksumSHA256 string
	CreatedAt      time.Time
	ReviewedAt     *time.Time
	ReviewedBy     *int
	Reason         string
	ExpiresOn      *time.Time
	RemindedAt     *time.Time
}

type ApprovedDriver struct {
	Name  string
	Email string
}

type Standing struct {
	Verified    bool
	CanGoOnline bool
}

type Verification struct {
	Documents []Document
	Standing
}

type Content struct {
	Document Document
	Bytes    []byte
}

func (documentType Type) Label() string {
	switch documentType {
	case DriverLicense:
		return "driver license"
	case VehicleRegistration:
		return "vehicle papers"
	case VehiclePhoto:
		return "vehicle photo"
	case FacePhoto:
		return "face photo"
	case VehicleInsurance:
		return "vehicle insurance"
	case GovernmentID:
		return "government ID"
	default:
		return "document"
	}
}

func ReviewNotice(documentType Type, status Status, reason string) (title, body string) {
	label := documentType.Label()
	if status == Approved {
		return "Document approved", "Your " + label + " " + documentType.pastBe() + " approved."
	}
	body = "Your " + label + " " + documentType.pastBe() + " not approved."
	if trimmed := strings.TrimSpace(reason); trimmed != "" {
		body += " Reason: " + strings.TrimSuffix(trimmed, ".") + "."
	}
	return "Document needs attention", body + " Upload a clear, current copy from Documents."
}
