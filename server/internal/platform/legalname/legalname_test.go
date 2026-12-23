package legalname

import (
	"strings"
	"testing"
)

func TestNormalizeAcceptsAFullNameWithAMiddleInitial(t *testing.T) {
	t.Parallel()

	for raw, want := range map[string]string{
		"Xyel D. Tenefrancia":          "Xyel D. Tenefrancia",
		"  juan  d.  dela cruz ":       "Juan D. Dela Cruz",
		"Ma. Teresa S. O'Neil-Santos":  "Ma. Teresa S. O'Neil-Santos",
		"José Ñ. Peña Jr.":             "José Ñ. Peña Jr.",
		"Juan Carlos D. De Los Santos": "Juan Carlos D. De Los Santos",
	} {
		if got, ok := Normalize(raw); !ok || got != want {
			t.Errorf("Normalize(%q) = %q, %v; want %q", raw, got, ok, want)
		}
	}
}

func TestNormalizeRefusesAnIncompleteName(t *testing.T) {
	t.Parallel()

	for _, raw := range []string{
		"", "Juan", "Juan Cruz", "Juan D.", "D. Cruz", "Juan D Cruz", "Juan Dela Cruz", "J. D. Cruz",
		"Juan D. C.", "Juan 2 D. Cruz", "<b>Juan</b> D. Cruz", "Juan\x00 D. Cruz",
		"Juan D. " + strings.Repeat("a", 100),
	} {
		if got, ok := Normalize(raw); ok {
			t.Errorf("Normalize(%q) = %q, want it refused", raw, got)
		}
	}
}
