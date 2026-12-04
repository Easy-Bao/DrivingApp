package ws

import (
	"context"
	"hash/fnv"
	"log/slog"
	"strings"
	"sync"
	"sync/atomic"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const (
	_outboundQueueSize           = 64
	_defaultMaxGlobalConnections = 10_000
	_defaultMaxUserConnections   = 8
	_topicShardCount             = 64
)

type Hub struct {
	// lifecycle orders Subscribe against Close so no subscription can be
	// registered after Close has collected the ones to shut down.
	lifecycle sync.RWMutex
	closed    atomic.Bool
	shards    [_topicShardCount]topicShard

	dispatchQueueSize int
	dispatch          chan event.Envelope
	dispatchDone      chan struct{}

	listener atomic.Pointer[topicListenerHolder]

	connMutex     sync.Mutex
	maxGlobal     int
	maxPerSubject int
	totalConns    int
	subjectConns  map[string]int
	activeConns   sync.WaitGroup
}

// TopicListener callbacks run with the topic shard locked and must not block or call back into the hub.
type TopicListener interface {
	TopicActive(topic string)
	TopicInactive(topic string)
}

type topicListenerHolder struct{ listener TopicListener }

// SetTopicListener may report a concurrently created topic active twice; listener must be idempotent.
func (hub *Hub) SetTopicListener(listener TopicListener) {
	if hub == nil || listener == nil {
		return
	}
	hub.listener.Store(&topicListenerHolder{listener: listener})
	for index := range hub.shards {
		shard := &hub.shards[index]
		shard.mutex.RLock()
		for topic := range shard.topics {
			listener.TopicActive(topic)
		}
		shard.mutex.RUnlock()
	}
}

func (hub *Hub) notifyTopic(topic string, active bool) {
	holder := hub.listener.Load()
	if holder == nil {
		return
	}
	if active {
		holder.listener.TopicActive(topic)
	} else {
		holder.listener.TopicInactive(topic)
	}
}

type topicShard struct {
	mutex  sync.RWMutex
	topics map[string]map[*Subscription]struct{}
}

func (hub *Hub) shard(topic string) *topicShard {
	hash := fnv.New32a()
	_, _ = hash.Write([]byte(topic))
	return &hub.shards[hash.Sum32()%_topicShardCount]
}

type HubOption func(*Hub)

func WithConnectionLimits(maxGlobal, maxPerSubject int) HubOption {
	return func(hub *Hub) {
		if maxGlobal > 0 {
			hub.maxGlobal = maxGlobal
		}
		if maxPerSubject > 0 {
			hub.maxPerSubject = maxPerSubject
		}
	}
}

func WithAsyncDelivery(queueSize int) HubOption {
	return func(hub *Hub) {
		if queueSize > 0 {
			hub.dispatchQueueSize = queueSize
		}
	}
}

type Subscription struct {
	hub            *Hub
	topics         []string
	events         chan event.Envelope
	evictionMutex  sync.Mutex
	evictionBuffer []event.Envelope
	closed         bool
	once           sync.Once
}

func NewHub(options ...HubOption) *Hub {
	hub := &Hub{
		maxGlobal:     _defaultMaxGlobalConnections,
		maxPerSubject: _defaultMaxUserConnections,
		subjectConns:  make(map[string]int),
	}
	for _, option := range options {
		if option != nil {
			option(hub)
		}
	}
	for index := range hub.shards {
		hub.shards[index].topics = make(map[string]map[*Subscription]struct{})
	}
	if hub.dispatchQueueSize > 0 {
		hub.dispatch = make(chan event.Envelope, hub.dispatchQueueSize)
		hub.dispatchDone = make(chan struct{})
		go hub.runDispatch()
	}
	return hub
}

func (hub *Hub) runDispatch() {
	defer close(hub.dispatchDone)
	for envelope := range hub.dispatch {
		hub.deliver(envelope)
	}
}

func (hub *Hub) AcquireConnection(subject string) (func(), bool) {
	if hub == nil {
		return func() {}, false
	}
	hub.lifecycle.RLock()
	defer hub.lifecycle.RUnlock()
	if hub.closed.Load() {
		return func() {}, false
	}
	hub.connMutex.Lock()
	defer hub.connMutex.Unlock()
	if hub.maxGlobal > 0 && hub.totalConns >= hub.maxGlobal {
		return func() {}, false
	}
	if subject != "" && hub.maxPerSubject > 0 && hub.subjectConns[subject] >= hub.maxPerSubject {
		return func() {}, false
	}
	hub.totalConns++
	if subject != "" {
		hub.subjectConns[subject]++
	}
	hub.activeConns.Add(1)
	var releaseOnce sync.Once
	return func() {
		releaseOnce.Do(func() {
			hub.connMutex.Lock()
			hub.totalConns--
			if subject != "" {
				if hub.subjectConns[subject] <= 1 {
					delete(hub.subjectConns, subject)
				} else {
					hub.subjectConns[subject]--
				}
			}
			hub.connMutex.Unlock()
			hub.activeConns.Done()
		})
	}, true
}

func (hub *Hub) Wait(ctx context.Context) error {
	if hub == nil {
		return nil
	}
	done := make(chan struct{})
	go func() {
		defer close(done)
		hub.activeConns.Wait()
	}()
	select {
	case <-done:
		return nil
	case <-ctx.Done():
		return ctx.Err()
	}
}

func (hub *Hub) Subscribe(topics ...string) *Subscription {
	subscription := &Subscription{
		hub:    hub,
		topics: uniqueTopics(topics),
		events: make(chan event.Envelope, _outboundQueueSize),
	}

	hub.lifecycle.RLock()
	defer hub.lifecycle.RUnlock()
	if hub.closed.Load() {
		subscription.closed = true
		subscription.once.Do(func() {})
		close(subscription.events)
		return subscription
	}
	for _, topic := range subscription.topics {
		shard := hub.shard(topic)
		shard.mutex.Lock()
		if shard.topics[topic] == nil {
			shard.topics[topic] = make(map[*Subscription]struct{})
			hub.notifyTopic(topic, true)
		}
		shard.topics[topic][subscription] = struct{}{}
		shard.mutex.Unlock()
	}
	return subscription
}

func (hub *Hub) Close() {
	hub.lifecycle.Lock()
	if hub.closed.Load() {
		hub.lifecycle.Unlock()
		return
	}
	hub.closed.Store(true)
	if hub.dispatch != nil {
		// Publishers enqueue under the read lock, so none can send after this.
		close(hub.dispatch)
	}
	hub.lifecycle.Unlock()
	if hub.dispatchDone != nil {
		<-hub.dispatchDone
	}

	subscriptions := make(map[*Subscription]struct{})
	for index := range hub.shards {
		shard := &hub.shards[index]
		shard.mutex.RLock()
		for _, members := range shard.topics {
			for subscription := range members {
				subscriptions[subscription] = struct{}{}
			}
		}
		shard.mutex.RUnlock()
	}

	for subscription := range subscriptions {
		subscription.Close()
	}
}

func (hub *Hub) Publish(envelope event.Envelope) {
	if hub.dispatch == nil {
		hub.deliver(envelope)
		return
	}
	hub.lifecycle.RLock()
	defer hub.lifecycle.RUnlock()
	if hub.closed.Load() {
		return
	}
	if envelope.Type.Droppable() {
		select {
		case hub.dispatch <- envelope:
		default:
		}
		return
	}
	hub.dispatch <- envelope
}

func (hub *Hub) deliver(envelope event.Envelope) {
	topics := envelope.Topics()
	if len(topics) == 0 || hub.closed.Load() {
		return
	}

	var targets []*Subscription
	if len(topics) == 1 {
		shard := hub.shard(topics[0])
		shard.mutex.RLock()
		subscribers := shard.topics[topics[0]]
		if len(subscribers) > 0 {
			targets = make([]*Subscription, 0, len(subscribers))
			for subscription := range subscribers {
				targets = append(targets, subscription)
			}
		}
		shard.mutex.RUnlock()
	} else {
		delivered := make(map[*Subscription]struct{})
		for _, topic := range topics {
			shard := hub.shard(topic)
			shard.mutex.RLock()
			for subscription := range shard.topics[topic] {
				if _, duplicate := delivered[subscription]; duplicate {
					continue
				}
				delivered[subscription] = struct{}{}
				targets = append(targets, subscription)
			}
			shard.mutex.RUnlock()
		}
	}

	if len(targets) == 0 {
		return
	}
	envelope = envelope.WithSharedEncoding()

	var slowSubscriptions []*Subscription
	for _, subscription := range targets {
		if !subscription.deliver(envelope) {
			slowSubscriptions = append(slowSubscriptions, subscription)
		}
	}

	for _, subscription := range slowSubscriptions {
		slog.Warn(
			"closing realtime subscription with a full outbound queue",
			"queue_capacity", cap(subscription.events),
			"topic_count", len(subscription.topics),
		)
		subscription.Close()
	}
}

func (subscription *Subscription) deliver(envelope event.Envelope) bool {
	// Serialize all sends on evictionMutex so no concurrent enqueue can steal capacity while eviction drains and refills events.
	subscription.evictionMutex.Lock()
	defer subscription.evictionMutex.Unlock()

	if subscription.closed {
		return true
	}

	select {
	case subscription.events <- envelope:
		return true
	default:
	}

	drained := subscription.evictionBuffer[:0]
	if cap(drained) < _outboundQueueSize {
		drained = make([]event.Envelope, 0, _outboundQueueSize+1)
	}
	defer func() {
		clear(drained[:cap(drained)])
		subscription.evictionBuffer = drained[:0]
	}()
drainLoop:
	for {
		select {
		case bufferedEvent, ok := <-subscription.events:
			if !ok {
				return false
			}
			drained = append(drained, bufferedEvent)
		default:
			break drainLoop
		}
	}

	droppableIndex := -1
	for index, bufferedEvent := range drained {
		if bufferedEvent.Type.Droppable() {
			droppableIndex = index
			break
		}
	}

	keep := false
	if len(drained) < _outboundQueueSize {
		drained = append(drained, envelope)
		keep = true
	} else if droppableIndex != -1 {
		drained = append(drained[:droppableIndex], drained[droppableIndex+1:]...)
		drained = append(drained, envelope)
		keep = true
	} else if envelope.Type.Droppable() {
		keep = true
	}

	for _, bufferedEvent := range drained {
		subscription.events <- bufferedEvent
	}
	return keep
}

func (hub *Hub) topicSubscriberCount(topic string) int {
	shard := hub.shard(topic)
	shard.mutex.RLock()
	defer shard.mutex.RUnlock()
	return len(shard.topics[topic])
}

func (subscription *Subscription) Events() <-chan event.Envelope {
	return subscription.events
}

func (subscription *Subscription) Close() {
	subscription.once.Do(func() {
		for _, topic := range subscription.topics {
			shard := subscription.hub.shard(topic)
			shard.mutex.Lock()
			members := shard.topics[topic]
			delete(members, subscription)
			if members != nil && len(members) == 0 {
				delete(shard.topics, topic)
				subscription.hub.notifyTopic(topic, false)
			}
			shard.mutex.Unlock()
		}
		subscription.evictionMutex.Lock()
		if !subscription.closed {
			subscription.closed = true
			close(subscription.events)
		}
		subscription.evictionMutex.Unlock()
	})
}

func uniqueTopics(topics []string) []string {
	unique := make(map[string]struct{}, len(topics))
	result := make([]string, 0, len(topics))
	for _, topic := range topics {
		trimmed := strings.TrimSpace(topic)
		if trimmed == "" {
			continue
		}
		if _, exists := unique[trimmed]; exists {
			continue
		}
		unique[trimmed] = struct{}{}
		result = append(result, trimmed)
	}
	return result
}
