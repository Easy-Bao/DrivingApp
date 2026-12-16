package domain

import (
	"errors"
	"strconv"
	"time"
)

const (
	CancellationGracePeriod = 2 * time.Minute
	BookingPauseWindow      = 24 * time.Hour
	BookingPauseThreshold   = 3
	BookingPauseBase        = 30 * time.Minute
	BookingPauseMax         = 24 * time.Hour
	BookingPausedCode       = "booking_paused"
)

var ErrBookingPaused = errors.New("booking is paused after repeated cancellations")

type BookingPausedError struct {
	Until time.Time
}

func (err BookingPausedError) Error() string {
	return ErrBookingPaused.Error()
}

func (err BookingPausedError) Is(target error) bool {
	return target == ErrBookingPaused
}

type PassengerCancellation struct {
	AcceptedAt  time.Time
	CancelledAt time.Time
}

func (cancellation PassengerCancellation) CountsTowardPause() bool {
	return cancellation.CancelledAt.Sub(cancellation.AcceptedAt) > CancellationGracePeriod
}

func BookingPauseDuration(count int) time.Duration {
	if count < BookingPauseThreshold {
		return 0
	}
	duration := BookingPauseBase
	for range count - BookingPauseThreshold {
		duration *= 2
		if duration >= BookingPauseMax {
			return BookingPauseMax
		}
	}
	return duration
}

func BookingPauseUntil(cancellations []PassengerCancellation, now time.Time) (time.Time, bool) {
	windowStart := now.Add(-BookingPauseWindow)
	count := 0
	var latest time.Time
	for _, cancellation := range cancellations {
		if cancellation.CancelledAt.Before(windowStart) || cancellation.CancelledAt.After(now) {
			continue
		}
		if !cancellation.CountsTowardPause() {
			continue
		}
		count++
		if cancellation.CancelledAt.After(latest) {
			latest = cancellation.CancelledAt
		}
	}
	duration := BookingPauseDuration(count)
	if duration == 0 {
		return time.Time{}, false
	}
	until := latest.Add(duration)
	return until, now.Before(until)
}

func RequireBookingAllowed(cancellations []PassengerCancellation, now time.Time) error {
	if until, paused := BookingPauseUntil(cancellations, now); paused {
		return BookingPausedError{Until: until}
	}
	return nil
}

func (err BookingPausedError) RetryAfter(now time.Time) time.Duration {
	return max(err.Until.Sub(now), time.Second)
}

func (err BookingPausedError) Message(now time.Time) string {
	return "Booking is paused after several cancellations. Try again in " +
		waitText(err.RetryAfter(now)) + "."
}

func waitText(wait time.Duration) string {
	minutes := int((wait + time.Minute - 1) / time.Minute)
	if minutes <= 1 {
		return "1 minute"
	}
	if minutes < 120 {
		return strconv.Itoa(minutes) + " minutes"
	}
	hours := (minutes + 59) / 60
	return strconv.Itoa(hours) + " hours"
}
