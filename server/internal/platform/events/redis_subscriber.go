package event

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"sync"
	"sync/atomic"
	"time"

	redisclient "github.com/redis/go-redis/v9"
)

const (
	_redisRetryInitial        = 100 * time.Millisecond
	_redisRetryMaximum        = 5 * time.Second
	_redisStablePeriod        = time.Minute
	_redisPubSubHealthTimeout = 15 * time.Second
	_redisPubSubPingTimeout   = 5 * time.Second
	// A frequent update addressed to several local recipients arrives once per
	// recipient channel; recently seen IDs let the copies be ignored.
	_recentTopicEventCount = 4096
)

// DistributedSubscriber forwards events published by other application
// processes to this process's sinks. It reconnects after Redis disconnects.
type DistributedSubscriber struct {
	client    *redisclient.Client
	origin    string
	channel   string
	sinks     []Sink
	logger    *slog.Logger
	ready     chan struct{}
	once      sync.Once
	connected atomic.Bool

	interestMutex   sync.Mutex
	interest        map[string]struct{}
	interestChanged chan struct{}
	recent          recentEventIDs
}

// TopicActive subscribes this process to frequent updates for topic. It never
// blocks, so it is safe to call while the caller holds a lock.
func (subscriber *DistributedSubscriber) TopicActive(topic string) {
	subscriber.setInterest(topic, true)
}

// TopicInactive stops frequent updates for topic.
func (subscriber *DistributedSubscriber) TopicInactive(topic string) {
	subscriber.setInterest(topic, false)
}

func (subscriber *DistributedSubscriber) setInterest(topic string, active bool) {
	if subscriber == nil || topic == "" {
		return
	}
	channel := topicChannel(subscriber.channel, topic)
	subscriber.interestMutex.Lock()
	if active {
		subscriber.interest[channel] = struct{}{}
	} else {
		delete(subscriber.interest, channel)
	}
	subscriber.interestMutex.Unlock()
	select {
	case subscriber.interestChanged <- struct{}{}:
	default:
	}
}

// syncTopicChannels keeps pubsub subscribed to the channels of topics with a
// local subscriber until stop closes. A fresh pubsub starts with none.
func (subscriber *DistributedSubscriber) syncTopicChannels(
	ctx context.Context,
	pubsub *redisclient.PubSub,
	stop <-chan struct{},
) {
	subscribed := make(map[string]struct{})
	for {
		subscriber.interestMutex.Lock()
		var add, remove []string
		for channel := range subscriber.interest {
			if _, ok := subscribed[channel]; !ok {
				add = append(add, channel)
			}
		}
		for channel := range subscribed {
			if _, ok := subscriber.interest[channel]; !ok {
				remove = append(remove, channel)
			}
		}
		subscriber.interestMutex.Unlock()

		if len(add) > 0 {
			if err := pubsub.Subscribe(ctx, add...); err != nil {
				// The receive loop reconnects on a broken connection and a
				// new sync starts from scratch.
				subscriber.log().WarnContext(ctx, "subscribe to realtime update channels failed", "error", err)
			} else {
				for _, channel := range add {
					subscribed[channel] = struct{}{}
				}
			}
		}
		if len(remove) > 0 {
			if err := pubsub.Unsubscribe(ctx, remove...); err != nil {
				subscriber.log().WarnContext(ctx, "unsubscribe from realtime update channels failed", "error", err)
			} else {
				for _, channel := range remove {
					delete(subscribed, channel)
				}
			}
		}

		select {
		case <-subscriber.interestChanged:
		case <-stop:
			return
		case <-ctx.Done():
			return
		}
	}
}

// recentEventIDs remembers the last IDs seen on recipient channels. Only the
// receive goroutine uses it.
type recentEventIDs struct {
	order []string
	next  int
	seen  map[string]struct{}
}

// add reports whether id is new, remembering it.
func (recent *recentEventIDs) add(id string) bool {
	if recent.seen == nil {
		recent.seen = make(map[string]struct{}, _recentTopicEventCount)
		recent.order = make([]string, _recentTopicEventCount)
	}
	if _, duplicate := recent.seen[id]; duplicate {
		return false
	}
	if evicted := recent.order[recent.next]; evicted != "" {
		delete(recent.seen, evicted)
	}
	recent.order[recent.next] = id
	recent.next = (recent.next + 1) % len(recent.order)
	recent.seen[id] = struct{}{}
	return true
}

func (subscriber *DistributedSubscriber) WithLogger(logger *slog.Logger) *DistributedSubscriber {
	if subscriber != nil && logger != nil {
		subscriber.logger = logger
	}
	return subscriber
}

// Connected reports whether the subscriber currently holds a live Pub/Sub
// subscription to Redis.
func (subscriber *DistributedSubscriber) Connected() bool {
	if subscriber == nil {
		return false
	}
	return subscriber.connected.Load()
}

func (subscriber *DistributedSubscriber) Ready() <-chan struct{} {
	if subscriber == nil || subscriber.ready == nil {
		closed := make(chan struct{})
		close(closed)
		return closed
	}
	return subscriber.ready
}

// Run blocks until ctx is canceled. The readiness channel closes after the
// first successful subscription, allowing the HTTP server to start only after
// this process can receive cross-node events.
func (subscriber *DistributedSubscriber) Run(ctx context.Context) error {
	if subscriber == nil || subscriber.client == nil {
		return errors.New("subscribe to realtime events: redis client is required")
	}
	if ctx == nil {
		return errors.New("subscribe to realtime events: context is required")
	}

	retryDelay := _redisRetryInitial
	initial := true
	for ctx.Err() == nil {
		pubsub := subscriber.client.Subscribe(ctx, subscriber.channel)
		stopCloseOnCancel := make(chan struct{})
		closeWatcherDone := make(chan struct{})
		go func() {
			defer close(closeWatcherDone)
			select {
			case <-ctx.Done():
				_ = pubsub.Close()
			case <-stopCloseOnCancel:
			}
		}()

		_, err := pubsub.Receive(ctx)
		var connectedAt time.Time
		if err == nil {
			connectedAt = time.Now()
			if !initial {
				subscriber.resetAfterGap()
			}
			subscriber.connected.Store(true)
			subscriber.once.Do(func() {
				if subscriber.ready != nil {
					close(subscriber.ready)
				}
			})
			stopTopicSync := make(chan struct{})
			topicSyncDone := make(chan struct{})
			go func() {
				defer close(topicSyncDone)
				subscriber.syncTopicChannels(ctx, pubsub, stopTopicSync)
			}()
			err = subscriber.receive(ctx, pubsub)
			close(stopTopicSync)
			<-topicSyncDone
			subscriber.connected.Store(false)
		}

		close(stopCloseOnCancel)
		<-closeWatcherDone
		_ = pubsub.Close()
		if ctx.Err() != nil {
			return nil
		}
		if initial && connectedAt.IsZero() {
			return fmt.Errorf("initial redis realtime event subscription failed: %w", err)
		}
		initial = false
		if !connectedAt.IsZero() && time.Since(connectedAt) >= _redisStablePeriod {
			retryDelay = _redisRetryInitial
		}
		subscriber.log().WarnContext(
			ctx,
			"redis realtime event subscription disconnected; retrying",
			"error", err,
			"retry_in", retryDelay,
		)
		if !waitForRedisRetry(ctx, retryDelay) {
			return nil
		}
		retryDelay = nextRedisRetry(retryDelay)
	}
	return nil
}

func (subscriber *DistributedSubscriber) receive(ctx context.Context, pubsub *redisclient.PubSub) error {
	for ctx.Err() == nil {
		received, err := pubsub.ReceiveTimeout(ctx, _redisPubSubHealthTimeout)
		if err != nil {
			var netErr net.Error
			if ctx.Err() == nil && errors.As(err, &netErr) && netErr.Timeout() {
				pingCtx, cancel := context.WithTimeout(ctx, _redisPubSubPingTimeout)
				pingErr := pubsub.Ping(pingCtx)
				cancel()
				if pingErr != nil {
					return fmt.Errorf("redis realtime pubsub health ping failed: %w", pingErr)
				}
				continue
			}
			return fmt.Errorf("receive redis realtime event: %w", err)
		}
		switch item := received.(type) {
		case *redisclient.Message:
			fromTopic := item.Channel != subscriber.channel
			if err := subscriber.dispatch(item.Payload, fromTopic); err != nil {
				subscriber.log().WarnContext(ctx, "ignore invalid redis realtime event", "error", err)
			}
		case *redisclient.Pong, *redisclient.Subscription:
		}
	}
	return ctx.Err()
}

func (subscriber *DistributedSubscriber) dispatch(payload string, fromTopic bool) error {
	var frame serializedEventFrame
	if err := json.Unmarshal([]byte(payload), &frame); err != nil {
		return fmt.Errorf("decode redis realtime event frame: %w", err)
	}
	if frame.Origin == "" || len(frame.Envelope) == 0 {
		return errors.New("redis realtime event frame is incomplete")
	}
	if frame.Origin == subscriber.origin {
		return nil
	}

	envelope, err := Decode(frame.Envelope)
	if err != nil {
		return fmt.Errorf("decode redis realtime event envelope: %w", err)
	}
	if fromTopic && !subscriber.recent.add(envelope.ID) {
		return nil
	}
	for _, sink := range subscriber.sinks {
		sink.Publish(envelope)
	}
	return nil
}

// resetAfterGap clears sinks that cache event-derived state, since events
// published during the disconnect are lost.
func (subscriber *DistributedSubscriber) resetAfterGap() {
	for _, sink := range subscriber.sinks {
		if aware, ok := sink.(GapAwareSink); ok {
			aware.ResetAfterEventGap()
		}
	}
}

func (subscriber *DistributedSubscriber) log() *slog.Logger {
	if subscriber != nil && subscriber.logger != nil {
		return subscriber.logger
	}
	return slog.Default()
}

func waitForRedisRetry(ctx context.Context, delay time.Duration) bool {
	timer := time.NewTimer(delay)
	defer timer.Stop()
	select {
	case <-ctx.Done():
		return false
	case <-timer.C:
		return true
	}
}

func nextRedisRetry(delay time.Duration) time.Duration {
	if delay >= _redisRetryMaximum/2 {
		return _redisRetryMaximum
	}
	return delay * 2
}
