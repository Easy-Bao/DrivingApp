package vehicle

import "testing"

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

func TestNormalizePlateAcceptsOnlyTheTwoPlateFormats(t *testing.T) {
	t.Parallel()

	for raw, want := range map[string]string{
		"ABC 123": "ABC 123", " abc   123 ": "ABC 123", "abcd1234": "ABCD 1234", "ABCD-1234": "ABCD 1234",
	} {
		if got, ok := NormalizePlate(raw); !ok || got != want {
			t.Errorf("NormalizePlate(%q) = %q, %v; want %q", raw, got, ok, want)
		}
	}
	for _, raw := range []string{
		"", "   ", "ABC 1234", "ABCD 123", "AB 123", "ABCDE 1234", "123 ABC", "1301-000001234567",
		"ABC\x00123", "ABC_123", "ÅBC 123", "ABC 123\nX",
	} {
		if got, ok := NormalizePlate(raw); ok {
			t.Errorf("NormalizePlate(%q) = %q, want it refused", raw, got)
		}
	}
}
