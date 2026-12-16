package domain

import (
	"errors"
	"strings"
	"testing"
	"time"
)

func TestListCursorRoundTrip(t *testing.T) {
	at := time.Date(2026, 12, 16, 8, 30, 15, 123456000, time.UTC)
	for _, cursor := range []ListCursor{{At: at, ID: 42}, {At: at, ID: 7, Tag: "rider"}} {
		parsed, err := ParseListCursor(cursor.String())
		if err != nil || parsed == nil || !parsed.At.Equal(cursor.At) || parsed.ID != cursor.ID || parsed.Tag != cursor.Tag {
			t.Fatalf("round trip %+v = %+v, %v", cursor, parsed, err)
		}
	}
	if cursor, err := ParseListCursor("  "); cursor != nil || err != nil {
		t.Fatalf("empty cursor = %+v, %v", cursor, err)
	}
}

func TestParseListCursorRejectsTampering(t *testing.T) {
	for _, raw := range []string{"abc", "1_", "0_4", "1765862400000000_-3", "1765862400000000_4_Rider", "1765862400000000_4_a_b", "1765862400000000_4_" + strings.Repeat("a", 17)} {
		if _, err := ParseListCursor(raw); !errors.Is(err, ErrInvalidListCursor) {
			t.Fatalf("ParseListCursor(%q) error = %v", raw, err)
		}
	}
}

func TestNewListQueryCleansAndLimitsSearch(t *testing.T) {
	query, err := NewListQuery("", "  Juan   dela  Cruz ")
	if err != nil || query.Search != "Juan dela Cruz" || query.After != nil {
		t.Fatalf("query = %+v, %v", query, err)
	}
	if _, err := NewListQuery("", strings.Repeat("x", MaxListSearchLength+1)); !errors.Is(err, ErrListSearchTooLong) {
		t.Fatalf("long search error = %v", err)
	}
	if pattern := (ListQuery{Search: `50%_off\`}).SearchPattern(); pattern != `%50\%\_off\\%` {
		t.Fatalf("pattern = %q", pattern)
	}
	if pattern := (ListQuery{}).SearchPattern(); pattern != "" {
		t.Fatalf("empty pattern = %q", pattern)
	}
}

func TestSearchRecordIDReadsRecordNumbers(t *testing.T) {
	for search, want := range map[string]int64{
		"STL-12":      12,
		"drv-3":       3,
		"#41":         41,
		"41":          41,
		"Juan":        0,
		"STL-":        0,
		"12 Rizal":    0,
		"TOOLONGID-9": 0,
	} {
		if got := (ListQuery{Search: search}).SearchRecordID(); got != want {
			t.Fatalf("SearchRecordID(%q) = %d, want %d", search, got, want)
		}
	}
}

func TestNewListPageCutsAtPageSize(t *testing.T) {
	at := time.Date(2026, 12, 16, 0, 0, 0, 0, time.UTC)
	cursorOf := func(id int) ListCursor { return ListCursor{At: at, ID: int64(id)} }
	page := NewListPage([]int{5, 4, 3}, 2, cursorOf)
	if len(page.Items) != 2 || !page.HasMore() || page.NextCursor != cursorOf(4).String() {
		t.Fatalf("page = %+v", page)
	}
	last := NewListPage([]int{2, 1}, 2, cursorOf)
	if len(last.Items) != 2 || last.HasMore() {
		t.Fatalf("last page = %+v", last)
	}
}
