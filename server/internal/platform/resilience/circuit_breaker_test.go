package resilience

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"strings"
	"testing"
	"testing/synctest"
	"time"
)

func TestCircuitBreakerUsesDefaultsForInvalidConfiguration(t *testing.T) {
	breaker := NewCircuitBreaker(CircuitBreakerConfig{})
	if breaker.failureThreshold != _defaultFailureThreshold {
		t.Fatalf("failure threshold = %d, want %d", breaker.failureThreshold, _defaultFailureThreshold)
	}
	if breaker.resetAfter != _defaultResetAfter {
		t.Fatalf("reset duration = %s, want %s", breaker.resetAfter, _defaultResetAfter)
	}
}

func TestCircuitBreakerOpensAfterThreshold(t *testing.T) {
	breaker := NewCircuitBreaker(CircuitBreakerConfig{
		FailureThreshold: 2,
		ResetAfter:       time.Minute,
	})
	failure := errors.New("downstream failed")
	operation := func(context.Context) error { return failure }

	if err := breaker.Do(context.Background(), operation); !errors.Is(err, failure) {
		t.Fatalf("first error = %v, want downstream failure", err)
	}
	if err := breaker.Do(context.Background(), operation); !errors.Is(err, failure) {
		t.Fatalf("second error = %v, want downstream failure", err)
	}
	if err := breaker.Do(context.Background(), operation); !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("third error = %v, want circuit open", err)
	}
}

func TestCircuitBreakerAllowsOneProbeAfterReset(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		breaker := NewCircuitBreaker(CircuitBreakerConfig{
			FailureThreshold: 1,
			ResetAfter:       time.Millisecond,
		})
		failure := errors.New("downstream failed")
		if err := breaker.Do(context.Background(), func(context.Context) error { return failure }); err == nil {
			t.Fatal("expected initial failure")
		}
		timer := time.NewTimer(2 * time.Millisecond)
		defer timer.Stop()
		<-timer.C
		synctest.Wait()
		if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); err != nil {
			t.Fatalf("probe error = %v, want nil", err)
		}
		if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); err != nil {
			t.Fatalf("post-probe error = %v, want nil", err)
		}
	})
}

func TestCircuitBreakerRejectsMissingDependencies(t *testing.T) {
	var breaker *CircuitBreaker
	nilBreakerErr := breaker.Do(context.Background(), func(context.Context) error {
		return nil
	})
	if !errors.Is(nilBreakerErr, ErrCircuitNotConfigured) {
		t.Fatalf("nil breaker error = %v, want %v", nilBreakerErr, ErrCircuitNotConfigured)
	}

	configured := NewCircuitBreaker(CircuitBreakerConfig{
		FailureThreshold: 1,
		ResetAfter:       time.Minute,
	})
	if err := configured.Do(nil, func(context.Context) error { return nil }); !errors.Is(err, ErrCircuitContextNil) {
		t.Fatalf("nil context error = %v, want %v", err, ErrCircuitContextNil)
	}
	if err := configured.Do(context.Background(), nil); !errors.Is(err, ErrCircuitOperationNil) {
		t.Fatalf("nil operation error = %v, want %v", err, ErrCircuitOperationNil)
	}
}

func TestCircuitBreakerIgnoresCallerCancellation(t *testing.T) {
	breaker := NewCircuitBreaker(CircuitBreakerConfig{FailureThreshold: 2, ResetAfter: time.Hour})

	for range 5 {
		ctx, cancel := context.WithCancel(context.Background())
		err := breaker.Do(ctx, func(ctx context.Context) error {
			cancel()
			return ctx.Err()
		})
		if !errors.Is(err, context.Canceled) {
			t.Fatalf("Do() error = %v, want context cancellation", err)
		}
	}

	if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); err != nil {
		t.Fatalf("healthy request rejected after cancellations: %v", err)
	}
}

func TestCircuitBreakerReleasesProbeOnPanic(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		breaker := NewCircuitBreaker(CircuitBreakerConfig{
			FailureThreshold: 1,
			ResetAfter:       time.Millisecond,
		})
		failure := errors.New("downstream failed")
		if err := breaker.Do(context.Background(), func(context.Context) error { return failure }); err == nil {
			t.Fatal("expected initial failure")
		}
		timer := time.NewTimer(2 * time.Millisecond)
		defer timer.Stop()
		<-timer.C
		synctest.Wait()

		func() {
			defer func() {
				_ = recover()
			}()
			_ = breaker.Do(context.Background(), func(context.Context) error {
				panic("unexpected downstream panic")
			})
		}()

		timer2 := time.NewTimer(2 * time.Millisecond)
		defer timer2.Stop()
		<-timer2.C
		synctest.Wait()

		if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); err != nil {
			t.Fatalf("post-panic probe failed: %v", err)
		}
	})
}

func TestCircuitBreakerTripsOnPanicInClosedState(t *testing.T) {
	breaker := NewCircuitBreaker(CircuitBreakerConfig{
		FailureThreshold: 2,
		ResetAfter:       time.Minute,
	})

	for range 2 {
		func() {
			defer func() { _ = recover() }()
			_ = breaker.Do(context.Background(), func(context.Context) error {
				panic("simulated panic in closed state")
			})
		}()
	}

	if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("expected ErrCircuitOpen after repeated panics, got %v", err)
	}
}

func TestCircuitBreakerStaleInFlightSuccessDoesNotCloseOpenCircuit(t *testing.T) {
	breaker := NewCircuitBreaker(CircuitBreakerConfig{
		FailureThreshold: 1,
		ResetAfter:       time.Hour,
	})

	started := make(chan struct{})
	release := make(chan struct{})
	done := make(chan error, 1)
	go func() {
		done <- breaker.Do(context.Background(), func(context.Context) error {
			close(started)
			<-release
			return nil
		})
	}()
	<-started

	if err := breaker.Do(context.Background(), func(context.Context) error {
		return errors.New("downstream outage")
	}); err == nil {
		t.Fatal("expected failure")
	}

	close(release)
	if err := <-done; err != nil {
		t.Fatalf("stale request error = %v, want nil", err)
	}

	if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("expected circuit to remain open after stale success, got %v", err)
	}
}

func TestCircuitBreakerDoesNotTripOnNonTripError(t *testing.T) {
	breaker := NewCircuitBreaker(CircuitBreakerConfig{
		FailureThreshold: 1,
		ResetAfter:       time.Hour,
	})
	badInput := errors.New("bad query")
	for range 3 {
		err := breaker.Do(context.Background(), func(context.Context) error {
			return NonTripError{Err: badInput}
		})
		if !errors.Is(err, badInput) {
			t.Fatalf("Do() error = %v, want wrapped badInput", err)
		}
	}
	if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); err != nil {
		t.Fatalf("NonTripError unexpectedly opened circuit: %v", err)
	}
}

func TestCircuitBreakerLogsOpeningAndRecovery(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		var output bytes.Buffer
		breaker := NewCircuitBreaker(CircuitBreakerConfig{
			Name:             "mapbox",
			FailureThreshold: 1,
			ResetAfter:       time.Millisecond,
			Logger:           slog.New(slog.NewJSONHandler(&output, nil)),
		})
		_ = breaker.Do(context.Background(), func(context.Context) error { return errors.New("down") })
		if !strings.Contains(output.String(), `"msg":"circuit opened"`) || !strings.Contains(output.String(), `"dependency":"mapbox"`) {
			t.Fatalf("open transition log = %s", output.String())
		}
		time.Sleep(2 * time.Millisecond)
		synctest.Wait()
		if err := breaker.Do(context.Background(), func(context.Context) error { return nil }); err != nil {
			t.Fatal(err)
		}
		if !strings.Contains(output.String(), `"msg":"circuit closed"`) {
			t.Fatalf("recovery log = %s", output.String())
		}
		if count := strings.Count(output.String(), "\n"); count != 2 {
			t.Fatalf("logged %d lines, want one per transition", count)
		}
	})
}
