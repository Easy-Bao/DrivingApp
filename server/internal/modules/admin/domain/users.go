package domain

import (
	"errors"
	"strings"
	"time"
	"unicode/utf8"
)

const MaxSuspensionReasonLength = 500

var (
	ErrUserNotFound              = errors.New("user not found")
	ErrUserAlreadySuspended      = errors.New("user is already suspended")
	ErrUserNotSuspended          = errors.New("user is not suspended")
	ErrSuspensionReasonRequired  = errors.New("a suspension reason is required")
	ErrSuspensionReasonTooLong   = errors.New("suspension reason is too long")
	ErrUnsupportedManagedAccount = errors.New("only drivers, riders and admins can be managed")
	ErrCannotSuspendSelf         = errors.New("admins cannot suspend their own account")
)

type ManagedRole string

const (
	ManagedDriverRole ManagedRole = "driver"
	ManagedRiderRole  ManagedRole = "passenger"
	ManagedAdminRole  ManagedRole = "admin"
)

func (role ManagedRole) Valid() bool {
	return role == ManagedDriverRole || role == ManagedRiderRole || role == ManagedAdminRole
}

func NewSuspensionReason(raw string) (string, error) {
	reason := strings.TrimSpace(raw)
	if reason == "" {
		return "", ErrSuspensionReasonRequired
	}
	if utf8.RuneCountInString(reason) > MaxSuspensionReasonLength {
		return "", ErrSuspensionReasonTooLong
	}
	return reason, nil
}

type AccountStanding struct {
	Status           string
	SuspensionReason string
	SuspendedAt      *time.Time
}

type ManagedDriver struct {
	ID             int
	Name           string
	Email          string
	Phone          string
	Verified       bool
	Standing       AccountStanding
	JoinedAt       time.Time
	VehicleType    string
	PlateNumber    string
	Rating         float64
	RatingCount    int64
	Online         bool
	WalletBalance  int64
	CompletedTrips int64
}

type ManagedRider struct {
	ID             int
	Name           string
	Email          string
	Phone          string
	Standing       AccountStanding
	JoinedAt       time.Time
	CompletedTrips int64
	CancelledTrips int64
	SpendAmount    int64
	Rating         float64
	RatingCount    int64
}
