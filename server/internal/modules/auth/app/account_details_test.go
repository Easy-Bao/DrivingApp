package app

import (
	"strings"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

func TestNormalizeAccountDetailsCleansDriverDetails(t *testing.T) {
	t.Parallel()

	got, valid := normalizeAccountDetails(accountDetails{
		Name: "  María  s. O'Neil-Santos Jr. ", Phone: " +639171234567 ", VehicleType: "bao bao", PlateNumber: "abc  123",
	}, domain.Driver)
	want := accountDetails{
		Name: "María S. O'Neil-Santos Jr.", Phone: "+639171234567", VehicleType: "Bao Bao", PlateNumber: "ABC 123",
	}
	if !valid || got != want {
		t.Fatalf("details = %+v, %v; want %+v", got, valid, want)
	}
}

func TestNormalizeAccountDetailsRefusesUnusableDriverDetails(t *testing.T) {
	t.Parallel()

	valid := accountDetails{Name: "Juan D. Cruz", Phone: "+639171234567", VehicleType: "Tricycle", PlateNumber: "ABC 123"}
	for name, change := range map[string]func(*accountDetails){
		"digits in the name":      func(details *accountDetails) { details.Name = "Juan 2 D. Cruz" },
		"no middle initial":       func(details *accountDetails) { details.Name = "Juan Cruz" },
		"a first name only":       func(details *accountDetails) { details.Name = "Juan" },
		"control characters":      func(details *accountDetails) { details.Name = "Juan\x00 D. Cruz" },
		"markup in the name":      func(details *accountDetails) { details.Name = "<b>Juan</b> D. Cruz" },
		"a single letter":         func(details *accountDetails) { details.Name = "J" },
		"an overlong name":        func(details *accountDetails) { details.Name = "Juan D. " + strings.Repeat("a", 101) },
		"a foreign number":        func(details *accountDetails) { details.Phone = "+14155550123" },
		"a landline":              func(details *accountDetails) { details.Phone = "+63281234567" },
		"an unsupported vehicle":  func(details *accountDetails) { details.VehicleType = "Sedan" },
		"a plate without a digit": func(details *accountDetails) { details.PlateNumber = "ABCDEF" },
	} {
		details := valid
		change(&details)
		if got, ok := normalizeAccountDetails(details, domain.Driver); ok {
			t.Errorf("%s was accepted as %+v", name, got)
		}
	}
}

func TestNormalizeAccountDetailsKeepsPassengerRules(t *testing.T) {
	t.Parallel()

	got, valid := normalizeAccountDetails(accountDetails{Name: "Ana 2", Phone: "+14155550123"}, domain.Passenger)
	if !valid || got.Name != "Ana 2" || got.Phone != "+14155550123" {
		t.Fatalf("details = %+v, %v", got, valid)
	}
}
