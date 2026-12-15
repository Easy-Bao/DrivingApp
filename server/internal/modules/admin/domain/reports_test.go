package domain

import (
	"testing"
	"time"
)

func TestReportRangeBoundsUseLocalCalendarDays(t *testing.T) {
	manila := time.FixedZone("Asia/Manila", 8*60*60)
	now := time.Date(2026, time.December, 15, 17, 30, 0, 0, time.UTC)
	for _, test := range []struct {
		value      ReportRange
		start, end string
	}{
		{ReportRangeToday, "2026-12-16T00:00:00+08:00", "2026-12-17T00:00:00+08:00"},
		{ReportRangeLast7Days, "2026-12-10T00:00:00+08:00", "2026-12-17T00:00:00+08:00"},
		{ReportRangeLast30Days, "2026-11-17T00:00:00+08:00", "2026-12-17T00:00:00+08:00"},
		{ReportRangeThisQuarter, "2026-10-01T00:00:00+08:00", "2026-12-17T00:00:00+08:00"},
	} {
		start, end := test.value.Bounds(now, manila)
		if start.Format(time.RFC3339) != test.start || end.Format(time.RFC3339) != test.end {
			t.Fatalf("%s = %s..%s, want %s..%s", test.value, start.Format(time.RFC3339), end.Format(time.RFC3339), test.start, test.end)
		}
	}
	if value, err := ParseReportRange(""); err != nil || value != ReportRangeLast30Days {
		t.Fatalf("default range = %q, %v", value, err)
	}
	if _, err := ParseReportRange("forever"); err != ErrInvalidReportRange {
		t.Fatalf("bad range error = %v", err)
	}
}
