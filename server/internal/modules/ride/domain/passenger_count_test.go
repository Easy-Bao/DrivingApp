package domain

import (
	"errors"
	"testing"
)

func TestParsePassengerCount(t *testing.T) {
	count := func(value int) *int { return &value }
	tests := []struct {
		name  string
		value *int
		want  int
		err   error
	}{
		{name: "missing means one person", want: 1},
		{name: "one", value: count(1), want: 1},
		{name: "a full vehicle", value: count(5), want: 5},
		{name: "nobody", value: count(0), err: ErrInvalidPassengerCount},
		{name: "negative", value: count(-1), err: ErrInvalidPassengerCount},
		{name: "too many", value: count(6), err: ErrInvalidPassengerCount},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			got, err := ParsePassengerCount(test.value)
			if got != test.want || !errors.Is(err, test.err) {
				t.Fatalf("ParsePassengerCount() = %d, %v; want %d, %v", got, err, test.want, test.err)
			}
		})
	}
}

func TestFreeSeats(t *testing.T) {
	for taken, want := range map[int64]int32{0: 5, 1: 4, 4: 1, 5: 0, 7: 0} {
		if got := FreeSeats(taken); got != want {
			t.Errorf("FreeSeats(%d) = %d, want %d", taken, got, want)
		}
	}
}
