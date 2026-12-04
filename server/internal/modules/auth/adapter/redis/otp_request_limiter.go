package redis

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"time"

	authports "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	redisclient "github.com/redis/go-redis/v9"
)

const (
	_defaultOTPRequestCooldown  = time.Minute
	_defaultOTPRequestWindow    = time.Hour
	_defaultOTPRequestWindowMax = 5
)

type OTPRequestLimiter struct {
	client    *redisclient.Client
	cooldown  time.Duration
	window    time.Duration
	windowMax int
}

var _ authports.OTPRequestLimiter = (*OTPRequestLimiter)(nil)

func NewOTPRequestLimiter(client *redisclient.Client) *OTPRequestLimiter {
	return &OTPRequestLimiter{
		client:    client,
		cooldown:  _defaultOTPRequestCooldown,
		window:    _defaultOTPRequestWindow,
		windowMax: _defaultOTPRequestWindowMax,
	}
}

func (limiter *OTPRequestLimiter) WithLimits(cooldown, window time.Duration, windowMax int) *OTPRequestLimiter {
	if cooldown > 0 {
		limiter.cooldown = cooldown
	}
	if window > 0 {
		limiter.window = window
	}
	if windowMax > 0 {
		limiter.windowMax = windowMax
	}
	return limiter
}

func (limiter *OTPRequestLimiter) Allow(ctx context.Context, scope, email string) (bool, error) {
	if limiter == nil || limiter.client == nil {
		return false, errors.New("otp request limiter is not configured")
	}
	base := otpRequestKey(scope, email)
	result, err := _allowOTPRequestScript.Run(
		ctx,
		limiter.client,
		[]string{base + ":cooldown", base + ":count"},
		limiter.cooldown.Milliseconds(),
		limiter.window.Milliseconds(),
		limiter.windowMax,
	).Int()
	if err != nil {
		return false, fmt.Errorf("check otp request limit: %w", err)
	}
	return result == 1, nil
}

func otpRequestKey(scope, email string) string {
	digest := sha256.Sum256([]byte(strings.ToLower(strings.TrimSpace(email))))
	return "auth:otp-request:" + scope + ":" + hex.EncodeToString(digest[:])
}

var _allowOTPRequestScript = redisclient.NewScript(`
if redis.call("EXISTS", KEYS[1]) == 1 then
  return 0
end
local count = tonumber(redis.call("GET", KEYS[2]) or "0")
if count >= tonumber(ARGV[3]) then
  return 0
end
count = redis.call("INCR", KEYS[2])
if count == 1 then
  redis.call("PEXPIRE", KEYS[2], ARGV[2])
end
redis.call("SET", KEYS[1], "1", "PX", ARGV[1])
return 1
`)
