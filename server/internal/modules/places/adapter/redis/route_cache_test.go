//go:build integration

package redis

import (
	"context"
	"os/exec"
	"path/filepath"
	"reflect"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/places/domain"
	redisclient "github.com/redis/go-redis/v9"
)

func TestRouteCacheRoundTripsBrieflyCachedRoutes(t *testing.T) {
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
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	for client.Ping(ctx).Err() != nil {
		if ctx.Err() != nil {
			t.Fatal(ctx.Err())
		}
		time.Sleep(10 * time.Millisecond)
	}

	cache := NewCache(client)
	route := &domain.Route{
		Preference:  "fastest",
		Profile:     "driving-traffic",
		DistanceKm:  4.2,
		DurationMin: 11.5,
		Polyline:    [][]float64{{123.437, 7.8257}, {123.45, 7.84}},
	}
	if err := cache.SetRoute(ctx, "route:test", route); err != nil {
		t.Fatal(err)
	}
	got, err := cache.GetRoute(ctx, "route:test")
	if err != nil || !reflect.DeepEqual(got, route) {
		t.Fatalf("GetRoute() = %#v, %v; want %#v", got, err, route)
	}
	if ttl := client.TTL(ctx, "location:route:test").Val(); ttl <= 0 || ttl > _defaultRouteCacheTTL {
		t.Fatalf("route ttl = %v, want at most %v", ttl, _defaultRouteCacheTTL)
	}
}
