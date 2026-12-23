package email

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"
)

type blockingSender struct {
	release chan struct{}
	mu      sync.Mutex
	sent    []string
	ready   error
}

func (sender *blockingSender) Send(_ context.Context, recipient, _ string) error {
	<-sender.release
	sender.mu.Lock()
	defer sender.mu.Unlock()
	sender.sent = append(sender.sent, recipient)
	return nil
}

func (sender *blockingSender) Ready() error { return sender.ready }

func (sender *blockingSender) sentCount() int {
	sender.mu.Lock()
	defer sender.mu.Unlock()
	return len(sender.sent)
}

func TestAsyncSenderReturnsBeforeTheMailServerAnswers(t *testing.T) {
	sender := &blockingSender{release: make(chan struct{})}
	async := NewAsyncSender(sender)

	returned := make(chan error, 1)
	go func() { returned <- async.Send(t.Context(), "a@example.test", "123456") }()
	select {
	case err := <-returned:
		if err != nil {
			t.Fatalf("Send() error = %v", err)
		}
	case <-time.After(time.Second):
		t.Fatal("Send() waited for delivery")
	}

	close(sender.release)
	if err := async.Close(t.Context()); err != nil {
		t.Fatalf("Close() error = %v", err)
	}
	if got := sender.sentCount(); got != 1 {
		t.Fatalf("delivered %d codes, want 1", got)
	}
}

func TestAsyncSenderCloseSendsQueuedCodesThenRefusesNewOnes(t *testing.T) {
	sender := &blockingSender{release: make(chan struct{})}
	async := NewAsyncSender(sender)
	for range 5 {
		if err := async.Send(t.Context(), "a@example.test", "123456"); err != nil {
			t.Fatalf("Send() error = %v", err)
		}
	}
	close(sender.release)

	if err := async.Close(t.Context()); err != nil {
		t.Fatalf("Close() error = %v", err)
	}
	if got := sender.sentCount(); got != 5 {
		t.Fatalf("delivered %d codes, want 5", got)
	}
	if err := async.Send(t.Context(), "a@example.test", "123456"); !errors.Is(err, ErrDeliveryClosed) {
		t.Fatalf("Send() after Close error = %v, want ErrDeliveryClosed", err)
	}
	if err := async.Close(t.Context()); err != nil {
		t.Fatalf("second Close() error = %v", err)
	}
}

func TestAsyncSenderRefusesWhenTheQueueIsFull(t *testing.T) {
	sender := &blockingSender{release: make(chan struct{})}
	async := NewAsyncSender(sender, WithAsyncQueueSize(1))
	t.Cleanup(func() {
		close(sender.release)
		_ = async.Close(context.Background())
	})

	var full error
	for range 4 {
		if err := async.Send(t.Context(), "a@example.test", "123456"); err != nil {
			full = err
			break
		}
		time.Sleep(10 * time.Millisecond)
	}
	if !errors.Is(full, ErrDeliveryQueueFull) {
		t.Fatalf("error = %v, want ErrDeliveryQueueFull", full)
	}
}

func TestAsyncSenderReportsMisconfigurationAtOnce(t *testing.T) {
	notConfigured := errors.New("mail is not configured")
	sender := &blockingSender{release: make(chan struct{}), ready: notConfigured}
	async := NewAsyncSender(sender)
	t.Cleanup(func() {
		close(sender.release)
		_ = async.Close(context.Background())
	})

	if err := async.Send(t.Context(), "a@example.test", "123456"); !errors.Is(err, notConfigured) {
		t.Fatalf("Send() error = %v, want the readiness error", err)
	}
}

func TestAsyncSenderCloseStopsWaitingWhenTheContextEnds(t *testing.T) {
	sender := &blockingSender{release: make(chan struct{})}
	async := NewAsyncSender(sender)
	if err := async.Send(t.Context(), "a@example.test", "123456"); err != nil {
		t.Fatalf("Send() error = %v", err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Millisecond)
	defer cancel()

	if err := async.Close(ctx); !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("Close() error = %v, want deadline exceeded", err)
	}
	close(sender.release)
}

type approvingSender struct {
	blockingSender
	approved []string
}

func (sender *approvingSender) NotifyDriverApproved(_ context.Context, recipient, name string) error {
	sender.approved = append(sender.approved, recipient+" "+name)
	return nil
}

func TestAsyncSenderDeliversDriverApprovals(t *testing.T) {
	sender := &approvingSender{}
	async := NewAsyncSender(sender)
	if err := async.NotifyDriverApproved(t.Context(), "juan@example.test", "Juan D. Cruz"); err != nil {
		t.Fatalf("NotifyDriverApproved() error = %v", err)
	}
	if err := async.Close(t.Context()); err != nil {
		t.Fatalf("Close() error = %v", err)
	}
	if len(sender.approved) != 1 || sender.approved[0] != "juan@example.test Juan D. Cruz" {
		t.Fatalf("approved = %v", sender.approved)
	}

	codesOnly := NewAsyncSender(&blockingSender{})
	if err := codesOnly.NotifyDriverApproved(t.Context(), "juan@example.test", ""); !errors.Is(err, ErrInvalidConfig) {
		t.Fatalf("sender without approvals error = %v, want ErrInvalidConfig", err)
	}
	if err := codesOnly.Close(t.Context()); err != nil {
		t.Fatal(err)
	}
}
