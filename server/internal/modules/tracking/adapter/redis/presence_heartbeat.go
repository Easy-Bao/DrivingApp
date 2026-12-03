package redis

import (
	"context"
	"log/slog"
	"strconv"
	"time"

	locationapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/tracking/app"
	redisclient "github.com/redis/go-redis/v9"
)

const (
	_presenceHeartbeatKeyPrefix = "driver:presence-heartbeat:"
	_defaultHeartbeatInterval   = 20 * time.Second
	_presenceHeartbeatTimeout   = time.Second
)

// PresenceTouch records an online driver's latest activity in the
// authoritative store.
type PresenceTouch func(ctx context.Context, driverID int) error

type heartbeatGate interface {
	SetNX(ctx context.Context, key, value string, expiration time.Duration) (bool, error)
	Del(ctx context.Context, key string) error
}

type goRedisHeartbeatGate struct {
	client *redisclient.Client
}

func (gate goRedisHeartbeatGate) SetNX(ctx context.Context, key, value string, expiration time.Duration) (bool, error) {
	return gate.client.SetNX(ctx, key, value, expiration).Result()
}

func (gate goRedisHeartbeatGate) Del(ctx context.Context, key string) error {
	return gate.client.Del(ctx, key).Err()
}

// PresenceHeartbeat writes a driver's activity to the authoritative store at
// most once per interval across all instances. A shared Redis key acts as the
// gate, so frequent location updates cost one key check instead of a
// database write each.
type PresenceHeartbeat struct {
	gate     heartbeatGate
	touch    PresenceTouch
	interval time.Duration
	logger   *slog.Logger
}

var _ locationapp.PresenceHeartbeat = (*PresenceHeartbeat)(nil)

func NewPresenceHeartbeat(
	client *redisclient.Client,
	touch PresenceTouch,
	interval time.Duration,
	logger *slog.Logger,
) *PresenceHeartbeat {
	var gate heartbeatGate
	if client != nil {
		gate = goRedisHeartbeatGate{client: client}
	}
	return newPresenceHeartbeat(gate, touch, interval, logger)
}

func newPresenceHeartbeat(
	gate heartbeatGate,
	touch PresenceTouch,
	interval time.Duration,
	logger *slog.Logger,
) *PresenceHeartbeat {
	if interval <= 0 {
		interval = _defaultHeartbeatInterval
	}
	if logger == nil {
		logger = slog.Default()
	}
	return &PresenceHeartbeat{gate: gate, touch: touch, interval: interval, logger: logger}
}

func (heartbeat *PresenceHeartbeat) Heartbeat(ctx context.Context, driverID string) {
	if heartbeat == nil || heartbeat.gate == nil || heartbeat.touch == nil {
		return
	}
	parsedID, err := strconv.Atoi(driverID)
	if err != nil || parsedID <= 0 {
		return
	}
	baseCtx := ctx
	if baseCtx == nil {
		baseCtx = context.Background()
	}
	writeCtx, cancel := context.WithTimeout(context.WithoutCancel(baseCtx), _presenceHeartbeatTimeout)
	defer cancel()

	key := _presenceHeartbeatKeyPrefix + strconv.Itoa(parsedID)
	acquired, err := heartbeat.gate.SetNX(writeCtx, key, "1", heartbeat.interval)
	if err != nil {
		heartbeat.logger.WarnContext(ctx, "check driver presence heartbeat gate failed", "error", err)
		return
	}
	if !acquired {
		return
	}
	if err := heartbeat.touch(writeCtx, parsedID); err != nil {
		// Let the next location update try again instead of waiting a full
		// interval with stale presence.
		if delErr := heartbeat.gate.Del(writeCtx, key); delErr != nil {
			heartbeat.logger.DebugContext(ctx, "release driver presence heartbeat gate failed", "error", delErr)
		}
		heartbeat.logger.WarnContext(ctx, "record driver presence heartbeat failed", "error", err)
	}
}
