package event

import (
	"context"
	"fmt"
	"strings"
	"testing"
	"time"

	redisclient "github.com/redis/go-redis/v9"
)

func TestDistributedSubscriberFailsFastOnInvalidClient(t *testing.T) {
	badClient := redisclient.NewClient(&redisclient.Options{
		Addr:        "127.0.0.1:54321",
		DialTimeout: 50 * time.Millisecond,
	})
	defer badClient.Close()

	_, subscriber := NewDistributedTransport(badClient)
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	err := subscriber.Run(ctx)
	if err == nil {
		t.Fatal("expected Run() to fail fast when Redis is unreachable, got nil")
	}
	if !strings.Contains(err.Error(), "initial redis realtime event subscription failed") {
		t.Fatalf("unexpected error message: %v", err)
	}
}

func TestDistributedSubscriberRequiresClient(t *testing.T) {
	subscriber := &DistributedSubscriber{}
	err := subscriber.Run(context.Background())
	if err == nil {
		t.Fatal("expected error on unconfigured subscriber")
	}
	if !strings.Contains(err.Error(), "redis client is required") {
		t.Fatalf("unexpected error message: %v", err)
	}
	if subscriber.Connected() {
		t.Fatal("unconfigured subscriber must report Connected() == false")
	}
	if (*DistributedSubscriber)(nil).Connected() {
		t.Fatal("nil subscriber must report Connected() == false")
	}
}

type recordingSink struct{ published int }

func (sink *recordingSink) Publish(Envelope) { sink.published++ }

type gapAwareRecordingSink struct {
	recordingSink
	resets int
}

func (sink *gapAwareRecordingSink) ResetAfterEventGap() { sink.resets++ }

func TestDistributedSubscriberResetsCachingSinksAfterAGap(t *testing.T) {
	plain := &recordingSink{}
	caching := &gapAwareRecordingSink{}
	_, subscriber := NewDistributedTransport(nil, plain, caching)

	subscriber.resetAfterGap()

	if caching.resets != 1 {
		t.Fatalf("caching sink resets = %d, want 1", caching.resets)
	}
	if plain.published != 0 || caching.published != 0 {
		t.Fatal("a reset must not publish events")
	}
}

func TestRecentEventIDsForgetsTheOldestOnceFull(t *testing.T) {
	var recent recentEventIDs
	if !recent.add("first") || recent.add("first") {
		t.Fatal("expected first to be new once and then a duplicate")
	}
	for index := range _recentTopicEventCount {
		recent.add(fmt.Sprintf("id-%d", index))
	}
	if !recent.add("first") {
		t.Fatal("expected the oldest ID to be forgotten once the window is full")
	}
}
