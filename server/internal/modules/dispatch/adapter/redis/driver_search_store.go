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

var _takeEndedDriverSearchesScript = redisclient.NewScript(`
local members = redis.call('ZRANGEBYSCORE', KEYS[1], '-inf', ARGV[1], 'LIMIT', 0, ARGV[2])
if #members == 0 then
	return {}
end
local details = redis.call('HMGET', KEYS[2], unpack(members))
redis.call('ZREM', KEYS[1], unpack(members))
redis.call('HDEL', KEYS[2], unpack(members))
local found = {}
for _, detail in ipairs(details) do
	if detail then
		table.insert(found, detail)
	end
end
return found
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

// TakeEnded removes the searches it returns, so each one is finished by a
// single server.
func (store *DriverSearchStore) TakeEnded(ctx context.Context, now time.Time, limit int) ([]domain.DriverSearch, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	if limit <= 0 {
		return nil, errors.New("driver search limit is invalid")
	}
	details, err := _takeEndedDriverSearchesScript.Run(
		ctx,
		store.client,
		[]string{_driverSearchEndsKey, _driverSearchDetailsKey},
		now.UnixMilli(),
		limit,
	).StringSlice()
	if err != nil {
		return nil, fmt.Errorf("take ended driver searches: %w", err)
	}
	searches := make([]domain.DriverSearch, 0, len(details))
	for _, detail := range details {
		var record driverSearchRecord
		if json.Unmarshal([]byte(detail), &record) != nil || record.PassengerID <= 0 {
			continue
		}
		searches = append(searches, domain.DriverSearch(record))
	}
	return searches, nil
}
