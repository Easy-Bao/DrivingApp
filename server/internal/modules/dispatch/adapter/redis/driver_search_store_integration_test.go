//go:build integration

package redis

import (
	"context"
	"os/exec"
	"path/filepath"
	"slices"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	redisclient "github.com/redis/go-redis/v9"
)

func TestRunningDriverSearchIsClaimedOnce(t *testing.T) {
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
	replaced := domain.DriverSearch{PassengerID: 3, PickupLatitude: 1, PickupLongitude: 1, EndsAt: now.Add(-time.Second)}
	first := domain.DriverSearch{PassengerID: 3, PickupLatitude: 7.8, PickupLongitude: 123.4, EndsAt: now}
	second := domain.DriverSearch{PassengerID: 4, EndsAt: now.Add(time.Second)}
	stopped := domain.DriverSearch{PassengerID: 5, EndsAt: now}
	for _, search := range []domain.DriverSearch{replaced, second, first, stopped} {
		if err := store.Save(ctx, search); err != nil {
			t.Fatal(err)
		}
	}
	if err := store.Remove(ctx, 5); err != nil {
		t.Fatal(err)
	}

	running, err := store.Running(ctx, 10)
	if err != nil || !slices.Equal(running, []domain.DriverSearch{first, second}) {
		t.Fatalf("Running() = %+v, %v; want the latest search of each passenger", running, err)
	}
	for _, claim := range []struct {
		search domain.DriverSearch
		want   bool
	}{{replaced, false}, {stopped, false}, {first, true}, {first, false}} {
		if claimed, err := store.Claim(ctx, claim.search); err != nil || claimed != claim.want {
			t.Fatalf("Claim(%+v) = %v, %v; want %v", claim.search, claimed, err, claim.want)
		}
	}
	if left, err := store.Running(ctx, 10); err != nil || !slices.Equal(left, []domain.DriverSearch{second}) {
		t.Fatalf("Running() after claims = %+v, %v", left, err)
	}
	if left := client.HLen(ctx, _driverSearchDetailsKey).Val(); left != 1 {
		t.Fatalf("details left = %d, want only the running search", left)
	}
}
