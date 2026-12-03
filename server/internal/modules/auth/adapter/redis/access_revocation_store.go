package redis

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	redisclient "github.com/redis/go-redis/v9"
)

const _accessRevocationKeyPrefix = "auth:revoked_after:"

type AccessRevocationStore struct {
	client *redisclient.Client
}

var _ security.AccessRevocationStore = (*AccessRevocationStore)(nil)

func NewAccessRevocationStore(client *redisclient.Client) *AccessRevocationStore {
	return &AccessRevocationStore{client: client}
}

func (store *AccessRevocationStore) RevokedAfter(
	ctx context.Context,
	subject string,
) (time.Time, bool, error) {
	if store == nil || store.client == nil {
		return time.Time{}, false, errors.New("access revocation store is not configured")
	}
	value, err := store.client.Get(ctx, _accessRevocationKeyPrefix+subject).Result()
	if errors.Is(err, redisclient.Nil) {
		return time.Time{}, false, nil
	}
	if err != nil {
		return time.Time{}, false, fmt.Errorf("read access revocation: %w", err)
	}
	unixMillis, err := strconv.ParseInt(value, 10, 64)
	if err != nil {
		return time.Time{}, false, fmt.Errorf("parse access revocation: %w", err)
	}
	return time.UnixMilli(unixMillis).UTC(), true, nil
}

func (store *AccessRevocationStore) RevokeBefore(
	ctx context.Context,
	subject string,
	at time.Time,
	ttl time.Duration,
) error {
	if store == nil || store.client == nil {
		return errors.New("access revocation store is not configured")
	}
	if err := store.client.Set(
		ctx,
		_accessRevocationKeyPrefix+subject,
		strconv.FormatInt(at.UnixMilli(), 10),
		ttl,
	).Err(); err != nil {
		return fmt.Errorf("store access revocation: %w", err)
	}
	return nil
}
