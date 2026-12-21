package domain

import (
	"errors"
	"strings"
	"testing"
)

func TestNewAdminSetupNormalizesInput(t *testing.T) {
	setup, err := NewAdminSetup("  Ops@Example.TEST ", "  Ops   Admin ", " +639171234567 ", "longenough")
	if err != nil {
		t.Fatalf("NewAdminSetup() error = %v", err)
	}
	if setup.Email != "ops@example.test" || setup.Name != "Ops Admin" || setup.Phone != "+639171234567" {
		t.Fatalf("NewAdminSetup() = %+v", setup)
	}
}

func TestNewAdminSetupRejectsBadInput(t *testing.T) {
	cases := map[string]struct {
		email, name, phone, password string
		want                         error
	}{
		"email":          {"not-an-email", "Ops", "+639171234567", "longenough", ErrAdminSetupEmail},
		"long email":     {strings.Repeat("a", 250) + "@b.com", "Ops", "+639171234567", "longenough", ErrAdminSetupEmail},
		"name":           {"ops@example.test", "  ", "+639171234567", "longenough", ErrAccountNameEmpty},
		"local phone":    {"ops@example.test", "Ops", "09171234567", "longenough", ErrAdminSetupPhone},
		"zero after +63": {"ops@example.test", "Ops", "+6309171234567", "longenough", ErrAdminSetupPhone},
		"short pass":     {"ops@example.test", "Ops", "+639171234567", "short", ErrAdminSetupPassword},
		"long password":  {"ops@example.test", "Ops", "+639171234567", strings.Repeat("a", 73), ErrAdminSetupPassword},
	}
	for name, tc := range cases {
		if _, err := NewAdminSetup(tc.email, tc.name, tc.phone, tc.password); !errors.Is(err, tc.want) {
			t.Fatalf("%s: error = %v, want %v", name, err, tc.want)
		}
	}
}
