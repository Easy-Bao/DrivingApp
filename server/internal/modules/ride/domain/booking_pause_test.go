package domain

import (
	"errors"
	"fmt"
	"testing"
	"time"
)

func cancelledAfter(now time.Time, ago, afterAcceptance time.Duration) PassengerCancellation {
	cancelledAt := now.Add(-ago)
	return PassengerCancellation{AcceptedAt: cancelledAt.Add(-afterAcceptance), CancelledAt: cancelledAt}
}

func TestBookingPauseDurationDoublesUpToADay(t *testing.T) {
	t.Parallel()

	want := map[int]time.Duration{
		0:  0,
		2:  0,
		3:  30 * time.Minute,
		4:  time.Hour,
		5:  2 * time.Hour,
		8:  16 * time.Hour,
		9:  24 * time.Hour,
		40: 24 * time.Hour,
	}
	for count, duration := range want {
		if got := BookingPauseDuration(count); got != duration {
			t.Errorf("BookingPauseDuration(%d) = %s, want %s", count, got, duration)
		}
	}
}

func TestBookingPausesAfterThreeLateCancellations(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 12, 16, 12, 0, 0, 0, time.UTC)
	late := 5 * time.Minute
	cancellations := []PassengerCancellation{
		cancelledAfter(now, 3*time.Hour, late),
		cancelledAfter(now, time.Hour, late),
	}
	if err := RequireBookingAllowed(cancellations, now); err != nil {
		t.Fatalf("two cancellations paused booking: %v", err)
	}

	cancellations = append(cancellations, cancelledAfter(now, 10*time.Minute, late))
	err := RequireBookingAllowed(cancellations, now)
	paused, ok := errors.AsType[BookingPausedError](err)
	if !ok || !errors.Is(err, ErrBookingPaused) {
		t.Fatalf("third cancellation error = %v, want booking paused", err)
	}
	if want := now.Add(20 * time.Minute); !paused.Until.Equal(want) {
		t.Fatalf("paused until %s, want %s", paused.Until, want)
	}
	if !errors.Is(fmt.Errorf("create ride: %w", err), ErrBookingPaused) {
		t.Fatal("wrapped pause is not recognized")
	}
	if message := paused.Message(now); message != "Booking is paused after several cancellations. Try again in 20 minutes." {
		t.Fatalf("message = %q", message)
	}
	if err := RequireBookingAllowed(cancellations, now.Add(20*time.Minute)); err != nil {
		t.Fatalf("pause did not end: %v", err)
	}
}

func TestBookingPauseIgnoresGraceAndOldCancellations(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 12, 16, 12, 0, 0, 0, time.UTC)
	cancellations := []PassengerCancellation{
		cancelledAfter(now, time.Minute, CancellationGracePeriod),
		cancelledAfter(now, 2*time.Minute, 30*time.Second),
		cancelledAfter(now, 25*time.Hour, time.Hour),
		cancelledAfter(now, 3*time.Minute, 3*time.Minute),
		cancelledAfter(now, 4*time.Minute, 3*time.Minute),
	}
	if _, paused := BookingPauseUntil(cancellations, now); paused {
		t.Fatal("free or expired cancellations paused booking")
	}
}

func TestBookingPauseMessageRoundsUp(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 12, 16, 12, 0, 0, 0, time.UTC)
	for wait, want := range map[time.Duration]string{
		10 * time.Second:             "1 minute",
		61 * time.Second:             "2 minutes",
		119 * time.Minute:            "119 minutes",
		2*time.Hour + 30*time.Minute: "3 hours",
	} {
		paused := BookingPausedError{Until: now.Add(wait)}
		if got := paused.Message(now); got != "Booking is paused after several cancellations. Try again in "+want+"." {
			t.Errorf("Message after %s = %q", wait, got)
		}
	}
}
