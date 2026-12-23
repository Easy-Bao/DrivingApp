package vehicle

import (
	"regexp"
	"strings"
)

const (
	BaoBao   = "Bao Bao"
	Tricycle = "Tricycle"
)

const PlateFormatMessage = "Enter the plate number as ABC 123 or ABCD 1234."

var (
	_platePattern    = regexp.MustCompile(`^([A-Z]{3,4})([0-9]{3,4})$`)
	_plateSeparators = strings.NewReplacer(" ", "", "-", "")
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
	compact := strings.ToUpper(_plateSeparators.Replace(strings.TrimSpace(raw)))
	parts := _platePattern.FindStringSubmatch(compact)
	if parts == nil || len(parts[1]) != len(parts[2]) {
		return "", false
	}
	return parts[1] + " " + parts[2], true
}

func lettersOnly(value string) string {
	return strings.Map(func(character rune) rune {
		if character >= 'a' && character <= 'z' {
			return character
		}
		return -1
	}, strings.ToLower(value))
}
