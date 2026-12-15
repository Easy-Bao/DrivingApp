package domain

import (
	"errors"
	"time"
)

const MaxModerationReasonLength = 500

var (
	ErrReviewNotFound     = errors.New("review not found")
	ErrReviewHasNoComment = errors.New("review has no comment")
	ErrReviewNotHidden    = errors.New("review comment is not hidden")
)

type ReviewKind string

const (
	ReviewKindRider  ReviewKind = "rider"
	ReviewKindDriver ReviewKind = "driver"
)

type ManagedReview struct {
	Kind         ReviewKind
	ID           int
	RideID       int
	Reference    string
	AuthorID     int
	AuthorName   string
	SubjectID    int
	SubjectName  string
	Rating       float64
	Comment      string
	CreatedAt    time.Time
	Hidden       bool
	HiddenReason string
	HiddenAt     *time.Time
	HiddenByName string
}
