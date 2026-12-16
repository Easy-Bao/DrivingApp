package domain

import (
	"errors"
	"strings"
	"time"
	"unicode/utf8"
)

const MaxAccountNameLength = 100

var (
	ErrAccountNotFound  = errors.New("admin account not found")
	ErrAccountNameEmpty = errors.New("a name is required")
	ErrAccountNameLong  = errors.New("name is too long")
)

type Account struct {
	ID       int
	Name     string
	Email    string
	Phone    string
	Role     string
	Status   string
	JoinedAt time.Time
}

func NewAccountName(raw string) (string, error) {
	name := strings.Join(strings.Fields(raw), " ")
	if name == "" {
		return "", ErrAccountNameEmpty
	}
	if utf8.RuneCountInString(name) > MaxAccountNameLength {
		return "", ErrAccountNameLong
	}
	return name, nil
}
