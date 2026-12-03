package email

import (
	"context"
	"errors"
	"log/slog"
	"sync"
	"time"

	authports "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
)

var (
	// ErrDeliveryQueueFull means too many codes are already waiting to be sent.
	ErrDeliveryQueueFull = errors.New("code delivery queue is full")
	// ErrDeliveryClosed means the sender is shutting down.
	ErrDeliveryClosed = errors.New("code delivery is closed")
)

const (
	_defaultAsyncQueueSize = 256
	_defaultAsyncWorkers   = 2
	_defaultAsyncTimeout   = 30 * time.Second
)

// readinessChecker is implemented by senders that can report a configuration
// problem without contacting the mail server.
type readinessChecker interface {
	Ready() error
}

type queuedCode struct {
	recipient string
	code      string
}

// AsyncSender hands codes to a small pool of workers so a request returns
// before the mail server answers. Without it, a request for a registered
// email waited on the mail exchange while one for an unknown email returned at
// once, which revealed whether the email was registered.
//
// AsyncSender owns its workers: Close stops accepting codes and waits for the
// queued ones to be sent.
type AsyncSender struct {
	sender  authports.OTPSender
	timeout time.Duration
	logger  *slog.Logger

	mu     sync.RWMutex
	closed bool
	queue  chan queuedCode
	done   sync.WaitGroup
}

var _ authports.OTPSender = (*AsyncSender)(nil)

type AsyncSenderOption func(*AsyncSender)

// WithAsyncTimeout bounds one delivery attempt.
func WithAsyncTimeout(timeout time.Duration) AsyncSenderOption {
	return func(sender *AsyncSender) {
		if timeout > 0 {
			sender.timeout = timeout
		}
	}
}

// WithAsyncLogger sets where failed deliveries are reported.
func WithAsyncLogger(logger *slog.Logger) AsyncSenderOption {
	return func(sender *AsyncSender) {
		if logger != nil {
			sender.logger = logger
		}
	}
}

// WithAsyncQueueSize sets how many codes may wait for a worker.
func WithAsyncQueueSize(size int) AsyncSenderOption {
	return func(sender *AsyncSender) {
		if size > 0 {
			sender.queue = make(chan queuedCode, size)
		}
	}
}

func NewAsyncSender(sender authports.OTPSender, options ...AsyncSenderOption) *AsyncSender {
	async := &AsyncSender{
		sender:  sender,
		timeout: _defaultAsyncTimeout,
		logger:  slog.Default(),
		queue:   make(chan queuedCode, _defaultAsyncQueueSize),
	}
	for _, option := range options {
		if option != nil {
			option(async)
		}
	}
	for range _defaultAsyncWorkers {
		async.done.Go(async.work)
	}
	return async
}

// Send queues the code and returns without waiting for the mail server. It
// fails only when the sender is misconfigured, full or shutting down.
func (async *AsyncSender) Send(ctx context.Context, recipient, code string) error {
	if async == nil || async.sender == nil {
		return ErrInvalidConfig
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	if checker, ok := async.sender.(readinessChecker); ok {
		if err := checker.Ready(); err != nil {
			return err
		}
	}
	async.mu.RLock()
	defer async.mu.RUnlock()
	if async.closed {
		return ErrDeliveryClosed
	}
	select {
	case async.queue <- queuedCode{recipient: recipient, code: code}:
		return nil
	default:
		return ErrDeliveryQueueFull
	}
}

// Close stops accepting codes and waits until the queued ones are sent or ctx
// ends.
func (async *AsyncSender) Close(ctx context.Context) error {
	if async == nil {
		return nil
	}
	async.mu.Lock()
	if !async.closed {
		async.closed = true
		close(async.queue)
	}
	async.mu.Unlock()

	finished := make(chan struct{})
	go func() {
		async.done.Wait()
		close(finished)
	}()
	select {
	case <-finished:
		return nil
	case <-ctx.Done():
		return ctx.Err()
	}
}

func (async *AsyncSender) work() {
	for queued := range async.queue {
		ctx, cancel := context.WithTimeout(context.Background(), async.timeout)
		err := async.sender.Send(ctx, queued.recipient, queued.code)
		cancel()
		if err != nil {
			// The recipient is left out so addresses stay out of the logs.
			async.logger.Warn("send verification code failed", "error", err)
		}
	}
}
