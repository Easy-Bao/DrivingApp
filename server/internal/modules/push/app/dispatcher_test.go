package app

import (
	"context"
	"errors"
	"fmt"
	"slices"
	"sync"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

type senderStub struct {
	mu     sync.Mutex
	sent   []string
	failed map[string]error
}

func (stub *senderStub) Send(_ context.Context, token string, _ domain.Message) error {
	stub.mu.Lock()
	defer stub.mu.Unlock()
	stub.sent = append(stub.sent, token)
	return stub.failed[token]
}

type directoryStub struct {
	mu        sync.Mutex
	devices   map[int][]string
	requested []int
	forgotten []string
}

func (stub *directoryStub) Devices(_ context.Context, userIDs []int) ([]domain.Device, error) {
	stub.mu.Lock()
	defer stub.mu.Unlock()
	stub.requested = append(stub.requested, userIDs...)
	var devices []domain.Device
	for _, userID := range userIDs {
		for _, token := range stub.devices[userID] {
			devices = append(devices, domain.Device{UserID: userID, Token: token})
		}
	}
	return devices, nil
}

func (stub *directoryStub) ForgetToken(_ context.Context, token string) error {
	stub.mu.Lock()
	defer stub.mu.Unlock()
	stub.forgotten = append(stub.forgotten, token)
	return nil
}

func closeDispatcher(t *testing.T, dispatcher *Dispatcher) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	if err := dispatcher.Close(ctx); err != nil {
		t.Fatalf("Close() error = %v", err)
	}
}

func TestNotifySendsToEveryDeviceOfEachRecipient(t *testing.T) {
	sender := &senderStub{}
	directory := &directoryStub{devices: map[int][]string{1: {"a", "b"}, 2: {"c"}}}
	dispatcher := NewDispatcher(sender, directory, nil)
	dispatcher.Notify(domain.Message{Title: "Hi"}, 1, 2, 2, 0)
	closeDispatcher(t, dispatcher)

	slices.Sort(sender.sent)
	if !slices.Equal(sender.sent, []string{"a", "b", "c"}) {
		t.Fatalf("sent = %v", sender.sent)
	}
	if !slices.Equal(directory.requested, []int{1, 2}) {
		t.Fatalf("requested = %v", directory.requested)
	}
}

func TestNotifyForgetsUnregisteredTokens(t *testing.T) {
	sender := &senderStub{failed: map[string]error{"dead": domain.ErrTokenUnregistered}}
	directory := &directoryStub{devices: map[int][]string{1: {"dead", "live"}}}
	dispatcher := NewDispatcher(sender, directory, nil)
	dispatcher.Notify(domain.Message{Title: "Hi"}, 1)
	closeDispatcher(t, dispatcher)

	if !slices.Equal(directory.forgotten, []string{"dead"}) {
		t.Fatalf("forgotten = %v", directory.forgotten)
	}
}

func TestNotifyRetriesOnlyTemporaryFailures(t *testing.T) {
	sender := &senderStub{failed: map[string]error{
		"busy":     fmt.Errorf("send: %w", domain.ErrTemporarilyUnavailable),
		"rejected": errors.New("rejected"),
	}}
	directory := &directoryStub{devices: map[int][]string{1: {"busy", "rejected", "live"}}}
	dispatcher := NewDispatcher(sender, directory, nil)
	dispatcher.retryDelays = []time.Duration{time.Millisecond, time.Millisecond}
	dispatcher.Notify(domain.Message{Title: "Hi"}, 1)
	closeDispatcher(t, dispatcher)

	slices.Sort(sender.sent)
	if !slices.Equal(sender.sent, []string{"busy", "busy", "busy", "live", "rejected"}) {
		t.Fatalf("sent = %v", sender.sent)
	}
	if len(directory.forgotten) != 0 {
		t.Fatalf("forgotten = %v", directory.forgotten)
	}
}

func TestDisabledDispatcherIgnoresNotifications(t *testing.T) {
	directory := &directoryStub{devices: map[int][]string{1: {"a"}}}
	dispatcher := NewDispatcher(nil, directory, nil)
	if dispatcher.Enabled() {
		t.Fatal("Enabled() = true without a sender")
	}
	dispatcher.Notify(domain.Message{Title: "Hi"}, 1)
	closeDispatcher(t, dispatcher)
	if len(directory.requested) != 0 {
		t.Fatalf("requested = %v", directory.requested)
	}
}

func TestClosedDispatcherDropsNotifications(t *testing.T) {
	sender := &senderStub{}
	directory := &directoryStub{devices: map[int][]string{1: {"a"}}}
	dispatcher := NewDispatcher(sender, directory, nil)
	closeDispatcher(t, dispatcher)
	dispatcher.Notify(domain.Message{Title: "Hi"}, 1)
	if len(sender.sent) != 0 {
		t.Fatalf("sent = %v", sender.sent)
	}
}
