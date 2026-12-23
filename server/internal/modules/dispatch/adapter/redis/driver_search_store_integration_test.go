//go:build integration

package redis

import (
	"context"
	"os/exec"
	"path/filepath"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	redisclient "github.com/redis/go-redis/v9"
)

func TestDriverSearchIsTakenOnceWhenItEnds(t *testing.T) {
	binary, err := exec.LookPath("redis-server")
	if err != nil {
		t.Skip("redis-server is required")
	}
	socket := filepath.Join(t.TempDir(), "redis.sock")
	process := exec.Command(binary, "--port", "0", "--unixsocket", socket, "--save", "", "--appendonly", "no")
	if err := process.Start(); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = process.Process.Kill(); _ = process.Wait() })
	client := redisclient.NewClient(&redisclient.Options{Network: "unix", Addr: socket})
	t.Cleanup(func() { _ = client.Close() })
	ctx, cancel := context.WithTimeout(t.Context(), 5*time.Second)
	defer cancel()
	for client.Ping(ctx).Err() != nil {
		if ctx.Err() != nil {
			t.Fatal(ctx.Err())
		}
		time.Sleep(10 * time.Millisecond)
	}

	store := NewDriverSearchStore(client)
	now := time.Date(2026, 12, 23, 10, 0, 0, 0, time.UTC)
	ended := domain.DriverSearch{PassengerID: 3, PickupLatitude: 7.8, PickupLongitude: 123.4, EndsAt: now}
	for _, search := range []domain.DriverSearch{
		{PassengerID: 3, PickupLatitude: 1, PickupLongitude: 1, EndsAt: now.Add(-time.Second)},
		ended,
		{PassengerID: 4, EndsAt: now.Add(time.Second)},
		{PassengerID: 5, EndsAt: now},
	} {
		if err := store.Save(ctx, search); err != nil {
			t.Fatal(err)
		}
	}
	if err := store.Remove(ctx, 5); err != nil {
		t.Fatal(err)
	}

	taken, err := store.TakeEnded(ctx, now, 10)
	if err != nil || len(taken) != 1 || taken[0] != ended {
		t.Fatalf("TakeEnded() = %+v, %v; want the latest search of passenger 3", taken, err)
	}
	if again, err := store.TakeEnded(ctx, now, 10); err != nil || len(again) != 0 {
		t.Fatalf("second TakeEnded() = %+v, %v", again, err)
	}
	if left := client.HLen(ctx, _driverSearchDetailsKey).Val(); left != 1 {
		t.Fatalf("details left = %d, want only the running search", left)
	}
}
