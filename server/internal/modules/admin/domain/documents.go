package domain

import (
	"errors"
	"time"
)

var ErrInvalidDocumentView = errors.New("document view must be pending, rejected or expiring")

type DocumentView string

const (
	DocumentsPending  DocumentView = "pending"
	DocumentsRejected DocumentView = "rejected"
	DocumentsExpiring DocumentView = "expiring"
)

func ParseDocumentView(raw string) (DocumentView, error) {
	switch DocumentView(raw) {
	case "", DocumentsPending:
		return DocumentsPending, nil
	case DocumentsRejected:
		return DocumentsRejected, nil
	case DocumentsExpiring:
		return DocumentsExpiring, nil
	default:
		return "", ErrInvalidDocumentView
	}
}

type DriverDocument struct {
	ID           int
	DriverID     int
	DriverName   string
	DriverEmail  string
	DriverPhone  string
	VehicleType  string
	PlateNumber  string
	Type         string
	Status       string
	ContentType  string
	SizeBytes    int64
	SubmittedAt  time.Time
	ReviewedAt   *time.Time
	ReviewerName string
	Reason       string
	ExpiresOn    *time.Time
	RemindedAt   *time.Time
	Replaced     bool
}
