package app

import "testing"

func TestFormatPesoMatchesAppFormatting(t *testing.T) {
	cases := map[int64]string{
		0:         "₱0.00",
		5:         "₱0.05",
		13050:     "₱130.50",
		123456789: "₱1,234,567.89",
		-2500:     "-₱25.00",
	}
	for centavos, want := range cases {
		if got := formatPeso(centavos); got != want {
			t.Errorf("formatPeso(%d) = %q, want %q", centavos, got, want)
		}
	}
}

func TestRouteSummary(t *testing.T) {
	cases := []struct{ pickup, dropoff, want string }{
		{"Plaza", "Airport", "Plaza to Airport"},
		{"Plaza", "", "Pickup at Plaza"},
		{"", "Airport", "Drop-off at Airport"},
		{" ", " ", ""},
	}
	for _, input := range cases {
		if got := routeSummary(input.pickup, input.dropoff); got != input.want {
			t.Errorf("routeSummary(%q, %q) = %q, want %q", input.pickup, input.dropoff, got, input.want)
		}
	}
}
