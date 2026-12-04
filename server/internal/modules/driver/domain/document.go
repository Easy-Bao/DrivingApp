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
	VehicleInsurance    Type = "vehicle_insurance"
	GovernmentID        Type = "government_id"
)

var (
	ErrInvalidDocumentType    = errors.New("invalid driver document type")
	ErrInvalidDocument        = errors.New("invalid driver document")
	ErrUnsupportedContentType = errors.New("unsupported driver document content type")
	ErrDocumentNotFound       = errors.New("driver document not found")
	ErrDocumentFinalized      = errors.New("driver document review is finalized")
	ErrDocumentCorrupt        = errors.New("driver document content failed integrity validation")
)

func RequiredTypes() []Type {
	return []Type{DriverLicense, VehicleRegistration, VehicleInsurance, GovernmentID}
}

func ParseType(value string) (Type, error) {
	documentType := Type(strings.TrimSpace(value))
	switch documentType {
	case DriverLicense, VehicleRegistration, VehicleInsurance, GovernmentID:
		return documentType, nil
	default:
		return "", ErrInvalidDocumentType
	}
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
		return "vehicle registration"
	case VehicleInsurance:
		return "vehicle insurance"
	case GovernmentID:
		return "government ID"
	default:
		return "document"
	}
}

func ReviewNotice(documentType Type, status Status) (title, body string) {
	label := documentType.Label()
	if status == Approved {
		return "Document approved", "Your " + label + " was approved."
	}
	return "Document needs attention", "Your " + label + " was not approved. Upload a clear, current copy from Documents."
}
