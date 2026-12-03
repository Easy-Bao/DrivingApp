package redis

import (
	"context"
	"errors"
	"testing"
	"time"
)

type heartbeatGateStub struct {
	held    map[string]bool
	deleted []string
}

func (stub *heartbeatGateStub) SetNX(_ context.Context, key, _ string, _ time.Duration) (bool, error) {
	if stub.held[key] {
		return false, nil
	}
	stub.held[key] = true
	return true, nil
}

func (stub *heartbeatGateStub) Del(_ context.Context, key string) error {
	delete(stub.held, key)
	stub.deleted = append(stub.deleted, key)
	return nil
}

func TestPresenceHeartbeatWritesOncePerInterval(t *testing.T) {
	gate := &heartbeatGateStub{held: map[string]bool{}}
	touched := []int{}
	heartbeat := newPresenceHeartbeat(gate, func(_ context.Context, driverID int) error {
		touched = append(touched, driverID)
		return nil
	}, time.Minute, nil)

	for range 5 {
		heartbeat.Heartbeat(context.Background(), "7")
	}
	heartbeat.Heartbeat(context.Background(), "8")
	heartbeat.Heartbeat(context.Background(), "not-a-driver")

	if len(touched) != 2 || touched[0] != 7 || touched[1] != 8 {
		t.Fatalf("touched = %v, want one write each for drivers 7 and 8", touched)
	}
}

func TestPresenceHeartbeatRetriesAfterAFailedWrite(t *testing.T) {
	gate := &heartbeatGateStub{held: map[string]bool{}}
	attempts := 0
	heartbeat := newPresenceHeartbeat(gate, func(context.Context, int) error {
		attempts++
		if attempts == 1 {
			return errors.New("database unavailable")
		}
		return nil
	}, time.Minute, nil)

	heartbeat.Heartbeat(context.Background(), "7")
	heartbeat.Heartbeat(context.Background(), "7")
	heartbeat.Heartbeat(context.Background(), "7")

	if attempts != 2 {
		t.Fatalf("attempts = %d, want a retry after the failure and then throttling", attempts)
	}
}
