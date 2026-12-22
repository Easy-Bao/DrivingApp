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
	ErrDeliveryQueueFull = errors.New("code delivery queue is full")
	ErrDeliveryClosed    = errors.New("code delivery is closed")
)

const (
	_defaultAsyncQueueSize = 256
	_defaultAsyncWorkers   = 2
	_defaultAsyncTimeout   = 30 * time.Second
)

type readinessChecker interface {
	Ready() error
}

type queuedCode struct {
	recipient string
	code      string
}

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

func WithAsyncTimeout(timeout time.Duration) AsyncSenderOption {
	return func(sender *AsyncSender) {
		if timeout > 0 {
			sender.timeout = timeout
		}
	}
}

func WithAsyncLogger(logger *slog.Logger) AsyncSenderOption {
	return func(sender *AsyncSender) {
		if logger != nil {
			sender.logger = logger
		}
	}
}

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

// Send queues a code for delivery. Success does not mean the mail was sent.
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
			// Do not add recipient addresses or codes to delivery logs.
			async.logger.Warn("send verification code failed", "error", err)
		}
	}
}
