//go:build integration

package event

import (
	"context"
	"fmt"
	"net"
	"os"
	"strings"
	"testing"
	"time"

	redisclient "github.com/redis/go-redis/v9"
)

func TestRedisEventTransportDeliversAcrossNodes(t *testing.T) {
	redisURL := strings.TrimSpace(os.Getenv("REDIS_URL"))
	if redisURL == "" {
		t.Skip("REDIS_URL is not set")
	}

	options, err := redisclient.ParseURL(redisURL)
	if err != nil {
		t.Fatalf("parse Redis URL: %v", err)
	}
	host, _, err := net.SplitHostPort(options.Addr)
	if err != nil || (host != "localhost" && !net.ParseIP(host).IsLoopback()) {
		t.Skip("realtime event integration test requires a loopback Redis URL")
	}

	firstClient := redisclient.NewClient(options)
	secondClient := redisclient.NewClient(options)
	t.Cleanup(func() { _ = firstClient.Close() })
	t.Cleanup(func() { _ = secondClient.Close() })

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := firstClient.Ping(ctx).Err(); err != nil {
		t.Fatalf("ping local Redis: %v", err)
	}
	if err := secondClient.Ping(ctx).Err(); err != nil {
		t.Fatalf("ping local Redis from second node: %v", err)
	}

	channel := fmt.Sprintf("%s:test:%s", _redisEventChannel, NewID())
	firstSink := &eventCapture{events: make(chan Envelope, 1)}
	secondSink := &eventCapture{events: make(chan Envelope, 1)}
	firstPublisher, firstSubscriber := newDistributedTransport(firstClient, channel, firstSink)
	_, secondSubscriber := newDistributedTransport(secondClient, channel, secondSink)
	stopFirst := runRedisSubscriber(t, ctx, firstSubscriber)
	defer stopFirst()
	stopSecond := runRedisSubscriber(t, ctx, secondSubscriber)
	defer stopSecond()

	envelope, err := New(
		NewID(),
		RideMatched,
		time.Now().UTC(),
		Scope{RideID: "ride-1", PassengerID: "passenger-1", DriverID: "driver-1"},
		map[string]any{"status": "assigned"},
	)
	if err != nil {
		t.Fatalf("create event envelope: %v", err)
	}
	if err := firstPublisher.Publish(ctx, envelope); err != nil {
		t.Fatalf("publish event from first node: %v", err)
	}

	if received := receiveEvent(t, ctx, firstSink.events); received.ID != envelope.ID {
		t.Fatalf("first node event ID = %q, want %q", received.ID, envelope.ID)
	}
	if received := receiveEvent(t, ctx, secondSink.events); received.ID != envelope.ID {
		t.Fatalf("second node event ID = %q, want %q", received.ID, envelope.ID)
	}
	select {
	case duplicate := <-firstSink.events:
		t.Fatalf("first node received its own Redis event twice: %#v", duplicate)
	default:
	}
}

func TestRedisEventTransportSendsFrequentUpdatesOnlyToInterestedNodes(t *testing.T) {
	redisURL := strings.TrimSpace(os.Getenv("REDIS_URL"))
	if redisURL == "" {
		t.Skip("REDIS_URL is not set")
	}
	options, err := redisclient.ParseURL(redisURL)
	if err != nil {
		t.Fatalf("parse Redis URL: %v", err)
	}
	host, _, err := net.SplitHostPort(options.Addr)
	if err != nil || (host != "localhost" && !net.ParseIP(host).IsLoopback()) {
		t.Skip("realtime event integration test requires a loopback Redis URL")
	}
	clients := make([]*redisclient.Client, 3)
	for index := range clients {
		clients[index] = redisclient.NewClient(options)
		client := clients[index]
		t.Cleanup(func() { _ = client.Close() })
	}
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()

	channel := fmt.Sprintf("%s:test:%s", _redisEventChannel, NewID())
	interestedSink := &eventCapture{events: make(chan Envelope, 4)}
	otherSink := &eventCapture{events: make(chan Envelope, 4)}
	publisher, publisherSubscriber := newDistributedTransport(clients[0], channel)
	_, interested := newDistributedTransport(clients[1], channel, interestedSink)
	_, other := newDistributedTransport(clients[2], channel, otherSink)
	// The interested node serves both the driver and the passenger.
	interested.TopicActive("driver:driver-1")
	interested.TopicActive("passenger:passenger-1")
	for _, subscriber := range []*DistributedSubscriber{publisherSubscriber, interested, other} {
		stop := runRedisSubscriber(t, ctx, subscriber)
		defer stop()
	}
	waitForSubscribers(t, ctx, clients[0], topicChannel(channel, "passenger:passenger-1"))

	update, err := New(
		NewID(),
		DriverLocationUpdated,
		time.Now().UTC(),
		Scope{RideID: "ride-1", PassengerID: "passenger-1", DriverID: "driver-1"},
		map[string]any{"location": map[string]any{"latitude": 7.8}},
	)
	if err != nil {
		t.Fatalf("create event envelope: %v", err)
	}
	if err := publisher.Publish(ctx, update); err != nil {
		t.Fatalf("publish update: %v", err)
	}

	if received := receiveEvent(t, ctx, interestedSink.events); received.ID != update.ID {
		t.Fatalf("interested node event ID = %q, want %q", received.ID, update.ID)
	}
	time.Sleep(200 * time.Millisecond)
	select {
	case duplicate := <-interestedSink.events:
		t.Fatalf("interested node received the update twice: %s", duplicate.ID)
	case unexpected := <-otherSink.events:
		t.Fatalf("a node without the recipients received %s", unexpected.ID)
	default:
	}
}

func waitForSubscribers(t *testing.T, ctx context.Context, client *redisclient.Client, channel string) {
	t.Helper()
	for ctx.Err() == nil {
		counts, err := client.PubSubNumSub(ctx, channel).Result()
		if err == nil && counts[channel] > 0 {
			return
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatalf("no subscriber joined %s", channel)
}

type eventCapture struct {
	events chan Envelope
}

func (capture *eventCapture) Publish(envelope Envelope) {
	capture.events <- envelope
}

func runRedisSubscriber(
	t *testing.T,
	ctx context.Context,
	subscriber *DistributedSubscriber,
) func() {
	t.Helper()
	subscriberContext, cancel := context.WithCancel(ctx)
	done := make(chan error, 1)
	go func() {
		done <- subscriber.Run(subscriberContext)
	}()
	select {
	case <-subscriber.Ready():
	case err := <-done:
		cancel()
		t.Fatalf("run Redis subscriber before ready: %v", err)
	case <-ctx.Done():
		cancel()
		t.Fatalf("wait for Redis subscriber readiness: %v", ctx.Err())
	}
	return func() {
		cancel()
		select {
		case err := <-done:
			if err != nil {
				t.Errorf("stop Redis subscriber: %v", err)
			}
		case <-time.After(time.Second):
			t.Error("Redis subscriber did not stop after cancellation")
		}
	}
}

func receiveEvent(
	t *testing.T,
	ctx context.Context,
	eventChannel <-chan Envelope,
) Envelope {
	t.Helper()
	select {
	case envelope := <-eventChannel:
		return envelope
	case <-ctx.Done():
		t.Fatalf("wait for Redis event delivery: %v", ctx.Err())
		return Envelope{}
	}
}
