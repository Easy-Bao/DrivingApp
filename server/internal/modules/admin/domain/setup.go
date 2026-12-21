package domain

import (
	"errors"
	"fmt"
	"net/mail"
	"regexp"
	"strings"
)

const (
	MaxAdminEmailLength      = 254
	MinAdminPasswordLength   = 8
	MaxAdminPasswordBytes    = 72
	MinAdminSetupTokenLength = 32
)

var adminPhonePattern = regexp.MustCompile(`^\+[1-9][0-9]{7,14}$`)

var (
	ErrAdminSetupClosed     = errors.New("an admin account already exists")
	ErrAdminSetupTaken      = errors.New("an account with this email or phone already exists")
	ErrAdminSetupEmailTaken = fmt.Errorf("%w: email", ErrAdminSetupTaken)
	ErrAdminSetupPhoneTaken = fmt.Errorf("%w: phone", ErrAdminSetupTaken)
	ErrAdminSetupEmail      = errors.New("a valid email is required")
	ErrAdminSetupPhone      = errors.New("a phone number in international format is required")
	ErrAdminSetupPassword   = errors.New("the password must be 8 to 72 bytes long")
)

type AdminSetup struct {
	Email    string
	Name     string
	Phone    string
	Password string
}

func NewAdminSetup(rawEmail, rawName, rawPhone, password string) (AdminSetup, error) {
	email, err := NewAdminEmail(rawEmail)
	if err != nil {
		return AdminSetup{}, err
	}
	name, err := NewAccountName(rawName)
	if err != nil {
		return AdminSetup{}, err
	}
	phone, err := NewAdminPhone(rawPhone)
	if err != nil {
		return AdminSetup{}, err
	}
	if err := ValidateAdminPassword(password); err != nil {
		return AdminSetup{}, err
	}
	return AdminSetup{Email: email, Name: name, Phone: phone, Password: password}, nil
}

func NewAdminEmail(raw string) (string, error) {
	email := strings.ToLower(strings.TrimSpace(raw))
	if len(email) > MaxAdminEmailLength {
		return "", ErrAdminSetupEmail
	}
	if parsed, err := mail.ParseAddress(email); err != nil || parsed.Address != email {
		return "", ErrAdminSetupEmail
	}
	return email, nil
}

func NewAdminPhone(raw string) (string, error) {
	phone := strings.TrimSpace(raw)
	// A Philippine number never keeps its trunk 0 after +63, so +6309… is a typo for +639….
	if !adminPhonePattern.MatchString(phone) || strings.HasPrefix(phone, "+630") {
		return "", ErrAdminSetupPhone
	}
	return phone, nil
}

func ValidateAdminPassword(password string) error {
	if len(password) < MinAdminPasswordLength || len(password) > MaxAdminPasswordBytes {
		return ErrAdminSetupPassword
	}
	return nil
}
