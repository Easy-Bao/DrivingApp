package redis

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	redisclient "github.com/redis/go-redis/v9"
)

const (
	_driverSearchEndsKey    = "dispatch:driver_searches:ends"
	_driverSearchDetailsKey = "dispatch:driver_searches:details"
)

var _claimDriverSearchScript = redisclient.NewScript(`
local endsAt = redis.call('ZSCORE', KEYS[1], ARGV[1])
if not endsAt or tonumber(endsAt) ~= tonumber(ARGV[2]) then
	return 0
end
redis.call('ZREM', KEYS[1], ARGV[1])
redis.call('HDEL', KEYS[2], ARGV[1])
return 1
`)

var _ app.DriverSearchStore = (*DriverSearchStore)(nil)

type DriverSearchStore struct {
	client *redisclient.Client
}

type driverSearchRecord struct {
	PassengerID     int       `json:"passenger_id"`
	PickupLatitude  float64   `json:"pickup_latitude"`
	PickupLongitude float64   `json:"pickup_longitude"`
	EndsAt          time.Time `json:"ends_at"`
}

func NewDriverSearchStore(client *redisclient.Client) *DriverSearchStore {
	return &DriverSearchStore{client: client}
}

func (store *DriverSearchStore) validate() error {
	if store == nil || store.client == nil {
		return app.ErrPersistenceUnavailable
	}
	return nil
}

func (store *DriverSearchStore) Save(ctx context.Context, search domain.DriverSearch) error {
	if err := store.validate(); err != nil {
		return err
	}
	detail, err := json.Marshal(driverSearchRecord(search))
	if err != nil {
		return fmt.Errorf("encode driver search: %w", err)
	}
	member := strconv.Itoa(search.PassengerID)
	if _, err := store.client.TxPipelined(ctx, func(pipe redisclient.Pipeliner) error {
		pipe.HSet(ctx, _driverSearchDetailsKey, member, detail)
		pipe.ZAdd(ctx, _driverSearchEndsKey, redisclient.Z{Score: float64(search.EndsAt.UnixMilli()), Member: member})
		return nil
	}); err != nil {
		return fmt.Errorf("save driver search: %w", err)
	}
	return nil
}

func (store *DriverSearchStore) Remove(ctx context.Context, passengerID int) error {
	if err := store.validate(); err != nil {
		return err
	}
	member := strconv.Itoa(passengerID)
	if _, err := store.client.TxPipelined(ctx, func(pipe redisclient.Pipeliner) error {
		pipe.ZRem(ctx, _driverSearchEndsKey, member)
		pipe.HDel(ctx, _driverSearchDetailsKey, member)
		return nil
	}); err != nil {
		return fmt.Errorf("remove driver search: %w", err)
	}
	return nil
}

func (store *DriverSearchStore) Running(ctx context.Context, limit int) ([]domain.DriverSearch, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	if limit <= 0 {
		return nil, errors.New("driver search limit is invalid")
	}
	members, err := store.client.ZRange(ctx, _driverSearchEndsKey, 0, int64(limit-1)).Result()
	if err != nil {
		return nil, fmt.Errorf("list running driver searches: %w", err)
	}
	if len(members) == 0 {
		return nil, nil
	}
	details, err := store.client.HMGet(ctx, _driverSearchDetailsKey, members...).Result()
	if err != nil {
		return nil, fmt.Errorf("read running driver searches: %w", err)
	}
	searches := make([]domain.DriverSearch, 0, len(details))
	for _, value := range details {
		detail, ok := value.(string)
		if !ok {
			continue
		}
		var record driverSearchRecord
		if json.Unmarshal([]byte(detail), &record) != nil || record.PassengerID <= 0 {
			continue
		}
		searches = append(searches, domain.DriverSearch(record))
	}
	return searches, nil
}

func (store *DriverSearchStore) Claim(ctx context.Context, search domain.DriverSearch) (bool, error) {
	if err := store.validate(); err != nil {
		return false, err
	}
	claimed, err := _claimDriverSearchScript.Run(
		ctx,
		store.client,
		[]string{_driverSearchEndsKey, _driverSearchDetailsKey},
		strconv.Itoa(search.PassengerID),
		search.EndsAt.UnixMilli(),
	).Bool()
	if err != nil {
		return false, fmt.Errorf("claim driver search: %w", err)
	}
	return claimed, nil
}
