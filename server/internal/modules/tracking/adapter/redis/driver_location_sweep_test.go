//go:build integration

package redis

import (
	"context"
	"os/exec"
	"path/filepath"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/tracking/domain"
	redis "github.com/redis/go-redis/v9"
)

func TestNearbySkipsExpiredDriversAndSweepRemovesThem(t *testing.T) {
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
	client := redis.NewClient(&redis.Options{Network: "unix", Addr: socket})
	t.Cleanup(func() { _ = client.Close() })
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	for client.Ping(ctx).Err() != nil {
		if ctx.Err() != nil {
			t.Fatal(ctx.Err())
		}
		time.Sleep(10 * time.Millisecond)
	}

	store := NewDriverLocationStore(client)
	if err := store.Upsert(ctx, domain.DriverPoint{
		DriverID: "7", Latitude: 14.5, Longitude: 121.0, ObservedAt: time.Now().UTC(),
	}); err != nil {
		t.Fatal(err)
	}
	seedExpired := func() {
		t.Helper()
		if err := client.GeoAdd(ctx, _driverLocationsKey, &redis.GeoLocation{
			Name: "8", Latitude: 14.5001, Longitude: 121.0001,
		}).Err(); err != nil {
			t.Fatal(err)
		}
		if err := client.ZAdd(ctx, _driverLocationExpiryKey, redis.Z{
			Score: float64(time.Now().Add(-time.Minute).UnixMilli()), Member: "8",
		}).Err(); err != nil {
			t.Fatal(err)
		}
	}
	seedExpired()

	points, err := store.Nearby(ctx, 14.5, 121.0, 1)
	if err != nil || len(points) != 1 || points[0].DriverID != "7" {
		t.Fatalf("Nearby() = %+v, %v; want only the live driver", points, err)
	}
	seedExpired()
	removed, err := store.SweepExpired(ctx)
	if err != nil || removed != 1 {
		t.Fatalf("SweepExpired() = %d, %v; want one expired driver", removed, err)
	}
	if members := client.ZRange(ctx, _driverLocationExpiryKey, 0, -1).Val(); len(members) != 1 || members[0] != "7" {
		t.Fatalf("expiry index = %v, want only the live driver", members)
	}
}
