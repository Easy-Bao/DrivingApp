package app

import (
	"context"
	"errors"
	"log/slog"
	"slices"
	"sync"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	"golang.org/x/sync/errgroup"
)

const (
	_defaultQueueSize       = 512
	_defaultWorkers         = 2
	_defaultDeliveryTimeout = 20 * time.Second
	_sendConcurrency        = 8
)

var _defaultRetryDelays = []time.Duration{time.Second, 3 * time.Second}

var ErrDispatcherClosed = errors.New("push dispatcher is closed")

type Sender interface {
	Send(ctx context.Context, token string, message domain.Message) error
}

type DeviceDirectory interface {
	Devices(ctx context.Context, userIDs []int) ([]domain.Device, error)
	ForgetToken(ctx context.Context, token string) error
}

type RecipientResolver func(ctx context.Context) ([]int, error)

type MessagePreparer func(ctx context.Context) (domain.Message, []int, error)

type delivery struct {
	prepare MessagePreparer
}

type Dispatcher struct {
	sender      Sender
	directory   DeviceDirectory
	logger      *slog.Logger
	timeout     time.Duration
	retryDelays []time.Duration

	mu     sync.RWMutex
	closed bool
	queue  chan delivery
	done   sync.WaitGroup
}

func NewDispatcher(sender Sender, directory DeviceDirectory, logger *slog.Logger) *Dispatcher {
	if logger == nil {
		logger = slog.Default()
	}
	dispatcher := &Dispatcher{
		sender:      sender,
		directory:   directory,
		logger:      logger,
		timeout:     _defaultDeliveryTimeout,
		retryDelays: _defaultRetryDelays,
		queue:       make(chan delivery, _defaultQueueSize),
	}
	if !dispatcher.Enabled() {
		return dispatcher
	}
	for range _defaultWorkers {
		dispatcher.done.Go(dispatcher.work)
	}
	return dispatcher
}

func (dispatcher *Dispatcher) Enabled() bool {
	return dispatcher != nil && dispatcher.sender != nil && dispatcher.directory != nil
}

func (dispatcher *Dispatcher) Notify(message domain.Message, userIDs ...int) {
	recipients := positiveUnique(userIDs)
	if len(recipients) == 0 {
		return
	}
	dispatcher.NotifyResolved(message, func(context.Context) ([]int, error) {
		return recipients, nil
	})
}

func (dispatcher *Dispatcher) NotifyResolved(message domain.Message, resolve RecipientResolver) {
	if resolve == nil {
		return
	}
	dispatcher.NotifyPrepared(func(ctx context.Context) (domain.Message, []int, error) {
		userIDs, err := resolve(ctx)
		return message, userIDs, err
	})
}

// NotifyPrepared queues work without waiting for delivery. A worker prepares
// the message; a full queue drops it.
func (dispatcher *Dispatcher) NotifyPrepared(prepare MessagePreparer) {
	if !dispatcher.Enabled() || prepare == nil {
		return
	}
	dispatcher.mu.RLock()
	defer dispatcher.mu.RUnlock()
	if dispatcher.closed {
		return
	}
	select {
	case dispatcher.queue <- delivery{prepare: prepare}:
	default:
		dispatcher.logger.Warn("push notification queue is full; dropping notification")
	}
}

// Close stops accepting work and waits for queued deliveries. Canceling ctx
// stops the wait, not the workers.
func (dispatcher *Dispatcher) Close(ctx context.Context) error {
	if dispatcher == nil {
		return nil
	}
	dispatcher.mu.Lock()
	if !dispatcher.closed {
		dispatcher.closed = true
		close(dispatcher.queue)
	}
	dispatcher.mu.Unlock()

	finished := make(chan struct{})
	go func() {
		dispatcher.done.Wait()
		close(finished)
	}()
	select {
	case <-finished:
		return nil
	case <-ctx.Done():
		return ctx.Err()
	}
}

func (dispatcher *Dispatcher) work() {
	for item := range dispatcher.queue {
		ctx, cancel := context.WithTimeout(context.Background(), dispatcher.timeout)
		dispatcher.deliver(ctx, item)
		cancel()
	}
}

func (dispatcher *Dispatcher) deliver(ctx context.Context, item delivery) {
	message, userIDs, err := item.prepare(ctx)
	if err != nil {
		dispatcher.logger.WarnContext(ctx, "prepare push notification failed", "error", err)
		return
	}
	userIDs = positiveUnique(userIDs)
	if len(userIDs) == 0 {
		return
	}
	devices, err := dispatcher.directory.Devices(ctx, userIDs)
	if err != nil {
		dispatcher.logger.WarnContext(ctx, "load push devices failed", "error", err)
		return
	}
	group, groupCtx := errgroup.WithContext(ctx)
	group.SetLimit(_sendConcurrency)
	for _, device := range devices {
		group.Go(func() error {
			dispatcher.send(groupCtx, device.Token, message)
			return nil
		})
	}
	_ = group.Wait()
}

func (dispatcher *Dispatcher) send(ctx context.Context, token string, message domain.Message) {
	err := dispatcher.sendWithRetry(ctx, token, message)
	if err == nil {
		return
	}
	if errors.Is(err, domain.ErrTokenUnregistered) {
		if forgetErr := dispatcher.directory.ForgetToken(ctx, token); forgetErr != nil {
			dispatcher.logger.WarnContext(ctx, "forget unregistered push token failed", "error", forgetErr)
		}
		return
	}
	dispatcher.logger.WarnContext(ctx, "send push notification failed", "error", err, "channel", message.Channel)
}

func (dispatcher *Dispatcher) sendWithRetry(ctx context.Context, token string, message domain.Message) error {
	err := dispatcher.sender.Send(ctx, token, message)
	for _, delay := range dispatcher.retryDelays {
		if !errors.Is(err, domain.ErrTemporarilyUnavailable) {
			return err
		}
		select {
		case <-ctx.Done():
			return err
		case <-time.After(delay):
		}
		err = dispatcher.sender.Send(ctx, token, message)
	}
	return err
}

func positiveUnique(values []int) []int {
	result := make([]int, 0, len(values))
	for _, value := range values {
		if value > 0 && !slices.Contains(result, value) {
			result = append(result, value)
		}
	}
	return result
}
