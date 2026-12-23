package ws

import (
	"context"
	"fmt"
	"slices"
	"sync"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

func TestHubDeliversOnlyToMatchingTopics(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	driver := hub.Subscribe("driver-1")
	passenger := hub.Subscribe("passenger-1")
	defer driver.Close()
	defer passenger.Close()

	envelope, err := event.New(
		"event-1",
		event.RideMatched,
		time.Now().UTC(),
		event.Scope{DriverID: "1"},
		map[string]any{},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(envelope)

	select {
	case received := <-driver.Events():
		t.Fatalf("unexpected event for nonmatching driver topic: %#v", received)
	default:
	}

	matchingDriver := hub.Subscribe("driver:1")
	defer matchingDriver.Close()
	hub.Publish(envelope)
	select {
	case received := <-matchingDriver.Events():
		if received.ID != envelope.ID {
			t.Fatalf("event ID = %q, want %q", received.ID, envelope.ID)
		}
	case <-time.After(time.Second):
		t.Fatal("matching topic did not receive event")
	}
	select {
	case received := <-passenger.Events():
		t.Fatalf("unexpected event for passenger topic: %#v", received)
	default:
	}
}

func TestSubscriptionCloseRemovesTopicMembership(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	subscription := hub.Subscribe("driver:1")
	subscription.Close()

	envelope, err := event.New(
		"event-1",
		event.PresenceUpdated,
		time.Now().UTC(),
		event.Scope{DriverID: "1"},
		map[string]any{},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(envelope)

	if _, open := <-subscription.Events(); open {
		t.Fatal("closed subscription remained open")
	}
}

func TestHubCloseTerminatesOpenSubscriptions(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	first := hub.Subscribe("driver:1")
	second := hub.Subscribe("passenger:1")
	hub.Close()

	for _, subscription := range []*Subscription{first, second} {
		if _, open := <-subscription.Events(); open {
			t.Fatal("hub close left a subscription open")
		}
	}
}

func TestClosedHubSubscribeAndCloseDoesNotPanic(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	hub.Close()

	sub := hub.Subscribe("driver:1")
	if _, open := <-sub.Events(); open {
		t.Fatal("subscription on closed hub should be immediately closed")
	}

	sub.Close()
}

func TestHubBurstDelivery(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	subscription := hub.Subscribe("driver:10")
	defer subscription.Close()

	const totalEvents = 30
	var publishers sync.WaitGroup
	for i := range totalEvents {
		envelope, err := event.New(
			fmt.Sprintf("event-%d", i),
			event.DriverLocationUpdated,
			time.Now().UTC(),
			event.Scope{DriverID: "10"},
			map[string]any{"seq": i},
		)
		if err != nil {
			t.Fatalf("New() error = %v", err)
		}
		publishers.Go(func() {
			hub.Publish(envelope)
		})
	}
	publishers.Wait()

	receivedEvents := make(map[string]struct{}, totalEvents)
	for len(receivedEvents) < totalEvents {
		select {
		case received, ok := <-subscription.Events():
			if !ok {
				t.Fatal("subscription channel closed prematurely")
			}
			if _, exists := receivedEvents[received.ID]; exists {
				t.Fatalf("received duplicate event %q", received.ID)
			}
			receivedEvents[received.ID] = struct{}{}
		case <-time.After(time.Second):
			t.Fatalf("timed out waiting for burst, received %d of %d events", len(receivedEvents), totalEvents)
		}
	}
	for expected := range totalEvents {
		expectedID := fmt.Sprintf("event-%d", expected)
		if _, exists := receivedEvents[expectedID]; !exists {
			t.Fatalf("event %q was not delivered", expectedID)
		}
	}

	select {
	case unexpected := <-subscription.Events():
		t.Fatalf("unexpected event remaining in channel: %#v", unexpected)
	default:
	}
}

func TestHubClosesSlowSubscriptionWhenQueueIsFull(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	subscription := hub.Subscribe("driver:10")
	defer subscription.Close()

	for i := 0; i <= _outboundQueueSize; i++ {
		envelope, err := event.New(
			fmt.Sprintf("event-%d", i),
			event.RideStatusChanged,
			time.Now().UTC(),
			event.Scope{DriverID: "10"},
			map[string]any{"seq": i},
		)
		if err != nil {
			t.Fatalf("New() error = %v", err)
		}
		hub.Publish(envelope)
	}

	delivered := 0
	for range subscription.Events() {
		delivered++
	}
	if delivered != _outboundQueueSize {
		t.Fatalf("events delivered before slow subscription closed = %d, want %d", delivered, _outboundQueueSize)
	}
}

func TestHubEvictsDroppableEventsWithoutClosingSubscription(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	subscription := hub.Subscribe("driver:10")
	defer subscription.Close()

	totalTelemetry := _outboundQueueSize + 20
	for i := range totalTelemetry {
		envelope, err := event.New(
			fmt.Sprintf("telemetry-%d", i),
			event.DriverLocationUpdated,
			time.Now().UTC(),
			event.Scope{DriverID: "10"},
			map[string]any{"seq": i},
		)
		if err != nil {
			t.Fatalf("New() error = %v", err)
		}
		hub.Publish(envelope)
	}

	if len(subscription.Events()) != _outboundQueueSize {
		t.Fatalf("expected queue length %d, got %d", _outboundQueueSize, len(subscription.Events()))
	}

	criticalEnvelope, err := event.New(
		"critical-1",
		event.RideStatusChanged,
		time.Now().UTC(),
		event.Scope{DriverID: "10"},
		map[string]any{"status": "in_transit"},
	)
	if err != nil {
		t.Fatalf("New() critical error = %v", err)
	}
	hub.Publish(criticalEnvelope)

	foundCritical := false
	for len(subscription.Events()) > 0 {
		received := <-subscription.Events()
		if received.ID == "critical-1" {
			foundCritical = true
		}
	}
	if !foundCritical {
		t.Fatal("expected critical event to be queued after evicting telemetry")
	}
	if !event.ChatMessagesRead.Droppable() {
		t.Fatal("expected ChatMessagesRead to be classified as droppable under queue pressure")
	}
}

func TestHubClosesChatRoomQueueInsteadOfDroppingMessages(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	subscription := hub.Subscribe("room:42")
	defer subscription.Close()

	publish := func(id string, eventType event.Type) {
		t.Helper()
		envelope, err := event.New(id, eventType, time.Now().UTC(), event.Scope{RoomID: "42"}, map[string]any{"id": id})
		if err != nil {
			t.Fatalf("New() error = %v", err)
		}
		hub.Publish(envelope)
	}

	publish("typing-0", event.ChatTypingChanged)
	for i := 1; i < _outboundQueueSize; i++ {
		publish(fmt.Sprintf("message-%d", i), event.ChatMessageCreated)
	}
	publish("message-overflow-1", event.ChatMessageCreated)
	if len(subscription.Events()) != _outboundQueueSize {
		t.Fatalf("queue length = %d, want %d", len(subscription.Events()), _outboundQueueSize)
	}

	publish("message-overflow-2", event.ChatMessageCreated)
	received := make([]string, 0, _outboundQueueSize)
	closed := false
	for !closed {
		select {
		case envelope, ok := <-subscription.Events():
			if !ok {
				closed = true
				continue
			}
			received = append(received, envelope.ID)
		default:
			t.Fatalf("queue stayed open after %d events; a chat message was dropped", len(received))
		}
	}
	if len(received) != _outboundQueueSize {
		t.Fatalf("delivered %d events before close, want %d", len(received), _outboundQueueSize)
	}
	if received[0] != "message-1" || received[len(received)-1] != "message-overflow-1" {
		t.Fatalf("typing was not evicted first: first=%s last=%s", received[0], received[len(received)-1])
	}
	if event.ChatMessageCreated.Droppable() {
		t.Fatal("chat messages must not be droppable")
	}
}

func TestHubConcurrentPublishersOnFullQueueDoNotBlockClose(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	subscription := hub.Subscribe("driver:10")

	done := make(chan struct{})
	go func() {
		defer close(done)
		var publishers sync.WaitGroup
		for worker := range 16 {
			publishers.Go(func() {
				for i := range 100 {
					envelope, err := event.New(
						fmt.Sprintf("telemetry-%d-%d", worker, i),
						event.DriverLocationUpdated,
						time.Now().UTC(),
						event.Scope{DriverID: "10"},
						map[string]any{"seq": i},
					)
					if err != nil {
						t.Errorf("New() error = %v", err)
						return
					}
					hub.Publish(envelope)
				}
			})
		}
		publishers.Wait()
		subscription.Close()
	}()

	select {
	case <-done:
	case <-time.After(5 * time.Second):
		t.Fatal("concurrent publishers or Close blocked on a full queue")
	}
}

func TestHubPublishSingleAndMultiTopicFastPath(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	defer hub.Close()

	emptyEnvelope := event.Envelope{}
	hub.Publish(emptyEnvelope)

	subA := hub.Subscribe("driver:alpha")
	subB := hub.Subscribe("passenger:beta")
	defer subA.Close()
	defer subB.Close()

	singleEnvelope, err := event.New(
		"evt-single",
		event.DriverLocationUpdated,
		time.Now().UTC(),
		event.Scope{DriverID: "alpha"},
		map[string]any{},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(singleEnvelope)

	select {
	case received := <-subA.Events():
		if received.ID != "evt-single" {
			t.Fatalf("subA received ID = %q, want evt-single", received.ID)
		}
	case <-time.After(time.Second):
		t.Fatal("subA timed out waiting for single topic event")
	}

	select {
	case unexp := <-subB.Events():
		t.Fatalf("subB received unexpected event: %#v", unexp)
	default:
	}

	multiSub := hub.Subscribe("topic:gamma")
	defer multiSub.Close()

	multiEnvelope, err := event.New(
		"evt-multi",
		event.RideMatched,
		time.Now().UTC(),
		event.Scope{DriverID: "alpha", PassengerID: "beta"},
		map[string]any{},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(multiEnvelope)

	for _, sub := range []*Subscription{subA, subB} {
		select {
		case received := <-sub.Events():
			if received.ID != "evt-multi" {
				t.Fatalf("received ID = %q, want evt-multi", received.ID)
			}
		case <-time.After(time.Second):
			t.Fatal("subscriber timed out waiting for multi topic event")
		}
	}
}

func TestHubEnforcesConnectionLimitsAndDrainsActiveConnections(t *testing.T) {
	t.Parallel()

	hub := NewHub(WithConnectionLimits(3, 2))
	rel1, ok := hub.AcquireConnection("user-1")
	if !ok {
		t.Fatal("first connection for user-1 should be allowed")
	}
	rel2, ok := hub.AcquireConnection("user-1")
	if !ok {
		t.Fatal("second connection for user-1 should be allowed")
	}
	if _, ok := hub.AcquireConnection("user-1"); ok {
		t.Fatal("third connection for user-1 should be rejected by per-subject cap")
	}
	rel3, ok := hub.AcquireConnection("user-2")
	if !ok {
		t.Fatal("first connection for user-2 should be allowed within global cap")
	}
	if _, ok := hub.AcquireConnection("user-3"); ok {
		t.Fatal("fourth global connection should be rejected by global cap")
	}

	waitDone := make(chan error, 1)
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), time.Second)
		defer cancel()
		waitDone <- hub.Wait(ctx)
	}()

	rel1()
	rel2()
	rel3()
	if err := <-waitDone; err != nil {
		t.Fatalf("hub.Wait() error = %v, want nil after releasing all connections", err)
	}
}

func TestHubPublishSharesOneEncodingAmongRecipients(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	first := hub.Subscribe(event.DriverPoolTopic)
	second := hub.Subscribe(event.DriverPoolTopic)
	defer first.Close()
	defer second.Close()
	envelope, err := event.New("event-1", event.RideOfferCreated, time.Now().UTC(), event.Scope{DriverPool: true}, map[string]any{})
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}

	hub.Publish(envelope)

	encodings := 0
	encode := func(value event.Envelope) ([]byte, error) {
		encodings++
		return value.Encode()
	}
	for _, subscription := range []*Subscription{first, second} {
		if _, err := (<-subscription.Events()).EncodeOnce("socket", encode); err != nil {
			t.Fatalf("EncodeOnce() error = %v", err)
		}
	}
	if encodings != 1 {
		t.Fatalf("encodings = %d, want 1 for two recipients", encodings)
	}
}

func BenchmarkHubPublishToDriverPool(b *testing.B) {
	hub := NewHub(WithConnectionLimits(10_000, 1))
	subscriptions := make([]*Subscription, 5_000)
	for index := range subscriptions {
		subscriptions[index] = hub.Subscribe(event.DriverPoolTopic)
	}
	defer hub.Close()
	envelope, err := event.New("event-1", event.RideOfferCreated, time.Now().UTC(), event.Scope{DriverPool: true}, map[string]any{"session": map[string]any{"id": "s-1"}})
	if err != nil {
		b.Fatal(err)
	}

	b.ReportAllocs()
	for b.Loop() {
		hub.Publish(envelope)
		for _, subscription := range subscriptions {
			received := <-subscription.Events()
			if _, err := received.EncodeOnce("socket", event.Envelope.Encode); err != nil {
				b.Fatal(err)
			}
		}
	}
}

func newTestEnvelope(t testing.TB, id string, eventType event.Type) event.Envelope {
	t.Helper()
	envelope, err := event.New(id, eventType, time.Now().UTC(), event.Scope{DriverID: "1"}, map[string]any{})
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	return envelope
}

func TestAsyncHubDeliversInPublishOrder(t *testing.T) {
	t.Parallel()

	hub := NewHub(WithAsyncDelivery(16))
	defer hub.Close()
	subscription := hub.Subscribe("driver:1")

	for index := range 10 {
		hub.Publish(newTestEnvelope(t, fmt.Sprintf("event-%d", index), event.RideStatusChanged))
	}

	for index := range 10 {
		select {
		case received := <-subscription.Events():
			if want := fmt.Sprintf("event-%d", index); received.ID != want {
				t.Fatalf("received %s, want %s", received.ID, want)
			}
		case <-time.After(time.Second):
			t.Fatalf("event %d was not delivered", index)
		}
	}
}

func TestAsyncHubSkipsDroppableEventsWhenTheQueueIsFull(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	hub.dispatch = make(chan event.Envelope, 1)
	defer hub.Close()
	hub.dispatch <- newTestEnvelope(t, "filler", event.RideStatusChanged)

	done := make(chan struct{})
	go func() {
		defer close(done)
		for range 100 {
			hub.Publish(newTestEnvelope(t, "location", event.DriverLocationUpdated))
		}
	}()
	select {
	case <-done:
	case <-time.After(time.Second):
		t.Fatal("publishing droppable events blocked on a full queue")
	}
	if queued := <-hub.dispatch; queued.ID != "filler" {
		t.Fatalf("queued %s, want the event already waiting", queued.ID)
	}
}

func TestAsyncHubCloseDeliversQueuedEvents(t *testing.T) {
	t.Parallel()

	hub := NewHub(WithAsyncDelivery(4))
	subscription := hub.Subscribe("driver:1")
	shard := hub.shard("driver:1")
	shard.mutex.Lock()
	for _, id := range []string{"first", "second", "third"} {
		hub.Publish(newTestEnvelope(t, id, event.RideStatusChanged))
	}
	closed := make(chan struct{})
	go func() {
		defer close(closed)
		hub.Close()
	}()
	for !hub.closed.Load() {
		time.Sleep(time.Millisecond)
	}
	shard.mutex.Unlock()
	<-closed

	var received []string
	for envelope := range subscription.Events() {
		received = append(received, envelope.ID)
	}
	if want := []string{"first", "second", "third"}; !slices.Equal(received, want) {
		t.Fatalf("received %v, want %v", received, want)
	}
}

func TestAsyncHubCloseStopsDelivery(t *testing.T) {
	t.Parallel()

	hub := NewHub(WithAsyncDelivery(4))
	subscription := hub.Subscribe("driver:1")
	hub.Close()

	hub.Publish(newTestEnvelope(t, "late", event.RideStatusChanged))

	if _, open := <-subscription.Events(); open {
		t.Fatal("expected the subscription to be closed without new events")
	}
}

type recordingTopicListener struct {
	mutex  sync.Mutex
	active map[string]bool
	events []string
}

func (listener *recordingTopicListener) TopicActive(topic string) {
	listener.mutex.Lock()
	defer listener.mutex.Unlock()
	listener.active[topic] = true
	listener.events = append(listener.events, "+"+topic)
}

func (listener *recordingTopicListener) TopicInactive(topic string) {
	listener.mutex.Lock()
	defer listener.mutex.Unlock()
	delete(listener.active, topic)
	listener.events = append(listener.events, "-"+topic)
}

func TestHubReportsTopicsGainingAndLosingLocalSubscribers(t *testing.T) {
	t.Parallel()

	hub := NewHub()
	defer hub.Close()
	existing := hub.Subscribe("driver:1")
	listener := &recordingTopicListener{active: map[string]bool{}}
	hub.SetTopicListener(listener)

	first := hub.Subscribe("passenger:2")
	second := hub.Subscribe("passenger:2")
	first.Close()
	if !listener.active["passenger:2"] {
		t.Fatal("topic reported inactive while a subscriber remains")
	}
	second.Close()
	existing.Close()

	want := []string{"+driver:1", "+passenger:2", "-passenger:2", "-driver:1"}
	if fmt.Sprint(listener.events) != fmt.Sprint(want) {
		t.Fatalf("topic reports = %v, want %v", listener.events, want)
	}
}
