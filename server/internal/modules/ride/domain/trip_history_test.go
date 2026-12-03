package domain

import "testing"

func TestTripHistorySearchPatternEscapesWildcards(t *testing.T) {
	filter := TripHistoryFilter{Search: `50%_off\`}
	if got, want := filter.SearchPattern(), `%50\%\_off\\%`; got != want {
		t.Fatalf("pattern = %q, want %q", got, want)
	}
	if (TripHistoryFilter{}).SearchPattern() != "" {
		t.Fatal("empty search should have no pattern")
	}
}
