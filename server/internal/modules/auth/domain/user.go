package domain

import "strings"

type Role string

const (
	Passenger Role = "passenger"
	Driver    Role = "driver"
)

type User struct {
	ID           int
	Email        string
	Phone        string
	Name         string
	Role         Role
	PasswordHash string
	IsVerified   bool
	VehicleType  string
	PlateNumber  string

	AccountStatus string
}

// IsActive reports whether the account status allows authentication and account updates.
func (user User) IsActive() bool {
	return user.AccountStatus == "" || user.AccountStatus == "active"
}

func NormalizeEmail(email string) string {
	return strings.ToLower(strings.TrimSpace(email))
}
