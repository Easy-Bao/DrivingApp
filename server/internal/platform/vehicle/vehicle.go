package vehicle

import (
	"strings"
	"unicode/utf8"
)

const (
	BaoBao   = "Bao Bao"
	Tricycle = "Tricycle"

	_minPlateCharacters = 3
	_maxPlateLength     = 32
)

func NormalizeType(raw string) (string, bool) {
	key := lettersOnly(raw)
	for _, vehicleType := range []string{BaoBao, Tricycle} {
		if key == lettersOnly(vehicleType) {
			return vehicleType, true
		}
	}
	return "", false
}

func NormalizePlate(raw string) (string, bool) {
	plate := strings.ToUpper(strings.Join(strings.Fields(raw), " "))
	if utf8.RuneCountInString(plate) > _maxPlateLength {
		return "", false
	}
	characters, digits := 0, 0
	for _, character := range plate {
		switch {
		case character >= '0' && character <= '9':
			characters++
			digits++
		case character >= 'A' && character <= 'Z':
			characters++
		case character == ' ' || character == '-':
		default:
			return "", false
		}
	}
	if characters < _minPlateCharacters || digits == 0 {
		return "", false
	}
	return plate, true
}

func lettersOnly(value string) string {
	return strings.Map(func(character rune) rune {
		if character >= 'a' && character <= 'z' {
			return character
		}
		return -1
	}, strings.ToLower(value))
}
