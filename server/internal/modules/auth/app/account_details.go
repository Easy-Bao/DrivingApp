package app

import (
	"regexp"
	"strings"
	"unicode"
	"unicode/utf8"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/vehicle"
)

const (
	_maxNameLength   = 100
	_nameSymbolRunes = " .,'’-"
)

var (
	_e164Phone      = regexp.MustCompile(`^\+[1-9][0-9]{7,14}$`)
	_philippineCell = regexp.MustCompile(`^\+639[0-9]{9}$`)
)

type accountDetails struct {
	Name        string
	Phone       string
	VehicleType string
	PlateNumber string
}

func normalizeAccountDetails(details accountDetails, role domain.Role) (accountDetails, bool) {
	normalized := accountDetails{
		Name:        strings.Join(strings.Fields(details.Name), " "),
		Phone:       strings.TrimSpace(details.Phone),
		VehicleType: strings.TrimSpace(details.VehicleType),
		PlateNumber: strings.TrimSpace(details.PlateNumber),
	}
	if normalized.Name == "" || utf8.RuneCountInString(normalized.Name) > _maxNameLength ||
		!_e164Phone.MatchString(normalized.Phone) {
		return accountDetails{}, false
	}
	if role != domain.Driver {
		return normalized, true
	}
	vehicleType, validType := vehicle.NormalizeType(normalized.VehicleType)
	plateNumber, validPlate := vehicle.NormalizePlate(normalized.PlateNumber)
	if !validType || !validPlate || !isLegalName(normalized.Name) || !_philippineCell.MatchString(normalized.Phone) {
		return accountDetails{}, false
	}
	normalized.VehicleType = vehicleType
	normalized.PlateNumber = plateNumber
	return normalized, true
}

func isLegalName(name string) bool {
	letters := 0
	for _, character := range name {
		switch {
		case unicode.IsLetter(character):
			letters++
		case unicode.IsMark(character), strings.ContainsRune(_nameSymbolRunes, character):
		default:
			return false
		}
	}
	return letters >= 2
}
