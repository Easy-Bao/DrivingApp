package domain

import (
	"errors"
	"strings"
	"time"
	"unicode/utf8"
)

const (
	MaxCancellationNoteLength = 500
	MaxSafetyNoteLength       = 1000
	CancellationReviewedEvent = "ride.cancellation_reviewed"
)

var (
	ErrReviewNoteRequired       = errors.New("a review note is required")
	ErrReviewNoteTooLong        = errors.New("review note is too long")
	ErrInvalidResponsibility    = errors.New("invalid cancellation responsibility")
	ErrTripNotCancelled         = errors.New("trip is not cancelled")
	ErrSafetyReportNotFound     = errors.New("safety report not found")
	ErrInvalidReportStatus      = errors.New("invalid safety report status")
	ErrEmergencyNotFound        = errors.New("emergency stop not found")
	ErrEmergencyAlreadyResolved = errors.New("emergency stop is already resolved")
)

var reviewableResponsibilities = map[string]bool{
	"passenger_fault": true,
	"driver_fault":    true,
	"system_fault":    true,
	"no_fault":        true,
	"safety_related":  true,
}

func NewReviewNote(raw string, limit int) (string, error) {
	note := strings.TrimSpace(raw)
	if note == "" {
		return "", ErrReviewNoteRequired
	}
	if utf8.RuneCountInString(note) > limit {
		return "", ErrReviewNoteTooLong
	}
	return note, nil
}

func NewCancellationVerdict(rawResponsibility, rawNote string) (string, string, error) {
	responsibility := strings.ToLower(strings.TrimSpace(rawResponsibility))
	if !reviewableResponsibilities[responsibility] {
		return "", "", ErrInvalidResponsibility
	}
	note, err := NewReviewNote(rawNote, MaxCancellationNoteLength)
	if err != nil {
		return "", "", err
	}
	return responsibility, note, nil
}

func NewReportDecision(rawStatus, rawNote string) (string, string, error) {
	status := strings.ToLower(strings.TrimSpace(rawStatus))
	switch status {
	case "under_review", "resolved", "dismissed":
	default:
		return "", "", ErrInvalidReportStatus
	}
	note, err := NewReviewNote(rawNote, MaxSafetyNoteLength)
	if err != nil {
		return "", "", err
	}
	return status, note, nil
}

type CancellationReview struct {
	Responsibility string
	Note           string
	ReviewerName   string
	ReviewedAt     time.Time
}

type SafetyReport struct {
	ID           int
	RideID       int
	Reference    string
	ReporterRole string
	Category     string
	Severity     string
	Description  string
	Status       string
	SubmittedAt  time.Time
	Reporter     TripParty
	Reported     TripParty
	Pickup       string
	Dropoff      string
	ReviewNote   string
	ReviewedAt   *time.Time
	ReviewerName string
}

// The rank must match the order of the safety report query: open reports first, then by severity.
func (report SafetyReport) ListCursor() ListCursor {
	rank := 0
	switch report.Severity {
	case "critical":
		rank = 2
	case "high":
		rank = 1
	}
	if report.Status == "submitted" || report.Status == "under_review" {
		rank += 3
	}
	return newRankedCursor(rank, report.SubmittedAt, int64(report.ID))
}

type EmergencyStop struct {
	ID                int64
	RideID            int
	Reference         string
	Reason            string
	Details           string
	FromStatus        string
	TriggeredAt       time.Time
	TriggeredByName   string
	TriggeredByRole   string
	Passenger         TripParty
	Driver            TripParty
	PlateNumber       string
	VehicleType       string
	Pickup            TripPlace
	Dropoff           TripPlace
	ResolutionSummary string
	ResolvedAt        *time.Time
	ResolverName      string
}

// The rank must match the order of the emergency query: unresolved stops come first.
func (stop EmergencyStop) ListCursor() ListCursor {
	rank := 0
	if stop.ResolvedAt == nil {
		rank = 1
	}
	return newRankedCursor(rank, stop.TriggeredAt, stop.ID)
}

func (stop EmergencyStop) Critical() bool {
	switch stop.Reason {
	case "accident", "medical_emergency", "threat_or_violence":
		return true
	default:
		return false
	}
}
