package http

import (
	"net/url"
	"strings"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func TestParseTripHistoryFilterReadsEveryField(t *testing.T) {
	filter, ok := parseTripHistoryFilter(url.Values{
		"status": {"canceled"},
		"from":   {"2026-11-01T00:00:00+08:00"},
		"to":     {"2026-12-01T00:00:00+08:00"},
		"q":      {"  Airport  "},
	})
	if !ok {
		t.Fatal("filter rejected")
	}
	wantFrom := time.Date(2026, 10, 31, 16, 0, 0, 0, time.UTC)
	if filter.Status != domain.RideCancelled || !filter.CreatedFrom.Equal(wantFrom) || filter.Search != "Airport" {
		t.Fatalf("filter = %+v", filter)
	}
	if filter.CreatedFrom.Location() != time.UTC {
		t.Fatalf("from is not UTC: %v", filter.CreatedFrom)
	}
}

func TestParseTripHistoryFilterRejectsBadInput(t *testing.T) {
	cases := map[string]url.Values{
		"active status":   {"status": {"in_transit"}},
		"unknown status":  {"status": {"lost"}},
		"bad time":        {"from": {"2026-11-01"}},
		"empty range":     {"from": {"2026-11-01T00:00:00Z"}, "to": {"2026-11-01T00:00:00Z"}},
		"long search":     {"q": {strings.Repeat("a", domain.MaxTripHistorySearchLength+1)}},
		"control in text": {"q": {"a\nb"}},
	}
	for name, values := range cases {
		if _, ok := parseTripHistoryFilter(values); ok {
			t.Errorf("%s accepted", name)
		}
	}
}

func TestFilteredHistoryScopeSeparatesFilters(t *testing.T) {
	base := "passenger-rides:4"
	if got := filteredHistoryScope(base, domain.TripHistoryFilter{}); got != base {
		t.Fatalf("unfiltered scope = %q", got)
	}
	completed := filteredHistoryScope(base, domain.TripHistoryFilter{Status: domain.RideCompleted})
	cancelled := filteredHistoryScope(base, domain.TripHistoryFilter{Status: domain.RideCancelled})
	if completed == base || completed == cancelled || len(completed) > len(base)+20 {
		t.Fatalf("scopes = %q %q", completed, cancelled)
	}
}
