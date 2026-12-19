package app

import (
	"strconv"
	"strings"
)

func formatPeso(centavos int64) string {
	sign := ""
	if centavos < 0 {
		sign = "-"
		centavos = -centavos
	}
	whole := strconv.FormatInt(centavos/100, 10)
	var grouped strings.Builder
	for index, digit := range whole {
		if index > 0 && (len(whole)-index)%3 == 0 {
			grouped.WriteByte(',')
		}
		grouped.WriteRune(digit)
	}
	fraction := centavos % 100
	return sign + "₱" + grouped.String() + "." + strconv.FormatInt(fraction/10, 10) + strconv.FormatInt(fraction%10, 10)
}

func routeSummary(pickup, dropoff string) string {
	pickup = strings.TrimSpace(pickup)
	dropoff = strings.TrimSpace(dropoff)
	switch {
	case pickup != "" && dropoff != "":
		return pickup + " to " + dropoff
	case pickup != "":
		return "Pickup at " + pickup
	case dropoff != "":
		return "Drop-off at " + dropoff
	default:
		return ""
	}
}

func joinSummary(parts ...string) string {
	kept := make([]string, 0, len(parts))
	for _, part := range parts {
		if part = strings.TrimSpace(part); part != "" {
			kept = append(kept, part)
		}
	}
	return strings.Join(kept, " · ")
}
