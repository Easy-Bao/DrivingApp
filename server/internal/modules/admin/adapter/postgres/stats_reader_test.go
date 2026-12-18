package postgres

import (
	"math"
	"testing"
)

func TestNewStatsReaderRejectsNilPool(t *testing.T) {
	if _, err := NewStatsReader(nil); err == nil {
		t.Fatal("expected nil PostgreSQL pool to be rejected")
	}
}

func TestCountToIntRejectsNegativeValues(t *testing.T) {
	if _, err := countToInt(-1); err == nil {
		t.Fatal("expected negative count to be rejected")
	}
}

func TestCountToIntMapsValidValues(t *testing.T) {
	value, err := countToInt(42)
	if err != nil {
		t.Fatalf("countToInt() error = %v", err)
	}
	if value != 42 {
		t.Fatalf("countToInt() = %d, want 42", value)
	}
}

func TestClampRowLimitBoundsRange(t *testing.T) {
	if got := clampRowLimit(-5, 200); got != 0 {
		t.Fatalf("clampRowLimit(-5, 200) = %d, want 0", got)
	}
	if got := clampRowLimit(500, 201); got != 201 {
		t.Fatalf("clampRowLimit(500, 201) = %d, want 201", got)
	}
	if got := clampRowLimit(50, 201); got != 50 {
		t.Fatalf("clampRowLimit(50, 201) = %d, want 50", got)
	}
}

func TestOptionalAdminIDGuardsInt32Range(t *testing.T) {
	if got, err := optionalAdminID(0); err != nil || got.Valid {
		t.Fatalf("optionalAdminID(0) = (%+v, %v), want invalid nil", got, err)
	}
	if got, err := optionalAdminID(9); err != nil || !got.Valid || got.Int32 != 9 {
		t.Fatalf("optionalAdminID(9) = (%+v, %v), want valid 9", got, err)
	}
	if math.MaxInt > math.MaxInt32 {
		if _, err := optionalAdminID(math.MaxInt32 + 1); err == nil {
			t.Fatal("expected int32 overflow admin id to fail")
		}
	}
}
