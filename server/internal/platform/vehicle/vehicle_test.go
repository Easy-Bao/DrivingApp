package vehicle

import (
	"strings"
	"testing"
)

func TestNormalizeTypeAcceptsOnlySupportedVehicles(t *testing.T) {
	t.Parallel()

	for raw, want := range map[string]string{
		"Bao Bao": BaoBao, " bao-bao ": BaoBao, "BAOBAO": BaoBao, "tricycle": Tricycle,
	} {
		if got, ok := NormalizeType(raw); !ok || got != want {
			t.Errorf("NormalizeType(%q) = %q, %v; want %q", raw, got, ok, want)
		}
	}
	for _, raw := range []string{"", "  ", "Sedan", "Tricycle<script>", "Bao"} {
		if got, ok := NormalizeType(raw); ok {
			t.Errorf("NormalizeType(%q) = %q, want it refused", raw, got)
		}
	}
}

func TestNormalizePlateUppercasesAndRefusesOtherCharacters(t *testing.T) {
	t.Parallel()

	for raw, want := range map[string]string{
		" abc   1234 ": "ABC 1234", "ab-12345": "AB-12345", "1301-000001234567": "1301-000001234567",
	} {
		if got, ok := NormalizePlate(raw); !ok || got != want {
			t.Errorf("NormalizePlate(%q) = %q, %v; want %q", raw, got, ok, want)
		}
	}
	for _, raw := range []string{"", "   ", "A1", "ABCDEF", "--- ---", "ABC\x001234", "ABC_1234", "ÅBC 1234", strings.Repeat("1", 33)} {
		if got, ok := NormalizePlate(raw); ok {
			t.Errorf("NormalizePlate(%q) = %q, want it refused", raw, got)
		}
	}
}
