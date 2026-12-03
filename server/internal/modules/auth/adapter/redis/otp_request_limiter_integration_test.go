//go:build integration

package redis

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

func localRedisClient(t *testing.T) *redisclient.Client {
	t.Helper()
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
		t.Skip("integration test requires a loopback Redis URL")
	}
	client := redisclient.NewClient(options)
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := client.Ping(ctx).Err(); err != nil {
		_ = client.Close()
		t.Fatalf("ping local Redis: %v", err)
	}
	t.Cleanup(func() { _ = client.Close() })
	return client
}

func TestOTPRequestLimiterSpacesOutAndCapsRequests(t *testing.T) {
	client := localRedisClient(t)
	ctx := t.Context()
	limiter := NewOTPRequestLimiter(client).WithLimits(150*time.Millisecond, time.Minute, 2)
	email := fmt.Sprintf("limit-%d@example.test", time.Now().UnixNano())
	t.Cleanup(func() {
		base := otpRequestKey("verification", email)
		_ = client.Del(context.Background(), base+":cooldown", base+":count").Err()
	})

	allow := func() bool {
		t.Helper()
		allowed, err := limiter.Allow(ctx, "verification", email)
		if err != nil {
			t.Fatalf("Allow() error = %v", err)
		}
		return allowed
	}

	if !allow() {
		t.Fatal("first request was refused")
	}
	if allow() {
		t.Fatal("request during the cooldown was allowed")
	}
	if other, err := limiter.Allow(ctx, "reset:passenger", email); err != nil || !other {
		t.Fatalf("other purpose allowed %t, error %v; want allowed", other, err)
	}
	time.Sleep(200 * time.Millisecond)
	if !allow() {
		t.Fatal("request after the cooldown was refused")
	}
	time.Sleep(200 * time.Millisecond)
	if allow() {
		t.Fatal("request over the window maximum was allowed")
	}

	base := otpRequestKey("verification", email)
	if strings.Contains(base, email) {
		t.Fatalf("limiter key %q holds the email", base)
	}
}
