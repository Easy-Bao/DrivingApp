package domain

import (
	"errors"
	"strings"
	"time"
	"unicode/utf8"
)

const MaxRejectionReasonLength = 500

var (
	ErrRejectionReasonRequired = errors.New("a rejection reason is required")
	ErrRejectionReasonTooLong  = errors.New("rejection reason is too long")
	ErrInvalidExpiryDate       = errors.New("expiry date must be a date like 2027-01-31")
	ErrExpiryDateInPast        = errors.New("expiry date is in the past")
	ErrNotReopenable           = errors.New("only the latest rejected document can be reopened")
	ErrNoExpiryDate            = errors.New("only approved documents with an expiry date can be reminded")
)

type ReviewDecision struct {
	Status    Status
	Reason    string
	ExpiresOn *time.Time
}

func NewReviewDecision(status, reason, expiresOn string, today time.Time) (ReviewDecision, error) {
	parsedStatus, err := ParseReviewStatus(status)
	if err != nil {
		return ReviewDecision{}, err
	}
	decision := ReviewDecision{Status: parsedStatus}
	if parsedStatus == Rejected {
		trimmed := strings.TrimSpace(reason)
		if trimmed == "" {
			return ReviewDecision{}, ErrRejectionReasonRequired
		}
		if utf8.RuneCountInString(trimmed) > MaxRejectionReasonLength {
			return ReviewDecision{}, ErrRejectionReasonTooLong
		}
		decision.Reason = trimmed
		return decision, nil
	}
	trimmedDate := strings.TrimSpace(expiresOn)
	if trimmedDate == "" {
		return decision, nil
	}
	date, err := time.Parse(time.DateOnly, trimmedDate)
	if err != nil {
		return ReviewDecision{}, ErrInvalidExpiryDate
	}
	startOfToday := time.Date(today.Year(), today.Month(), today.Day(), 0, 0, 0, 0, time.UTC)
	if date.Before(startOfToday) {
		return ReviewDecision{}, ErrExpiryDateInPast
	}
	decision.ExpiresOn = &date
	return decision, nil
}

func (documentType Type) isPlural() bool {
	return documentType == VehicleRegistration
}

func (documentType Type) pastBe() string {
	if documentType.isPlural() {
		return "were"
	}
	return "was"
}

type ExpiryWindow struct {
	ExpiresFrom  time.Time
	DueBy        time.Time
	RemindBefore time.Time
	SentAt       time.Time
}

func ExpiryNotice(documentType Type, expiresOn time.Time, today time.Time) (title, body string) {
	label := documentType.Label()
	date := expiresOn.Format("Jan 2, 2006")
	title = "Renew your " + label
	startOfToday := time.Date(today.Year(), today.Month(), today.Day(), 0, 0, 0, 0, time.UTC)
	verb := "expires"
	if documentType.isPlural() {
		verb = "expire"
	}
	if expiresOn.Before(startOfToday) {
		verb = "expired"
	}
	return title, "Your " + label + " " + verb + " on " + date + ". Upload a current copy from Documents."
}
