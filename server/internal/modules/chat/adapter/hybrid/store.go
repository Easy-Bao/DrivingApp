package hybrid

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"strings"
	"time"

	chatpostgres "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/adapter/postgres"
	chatredis "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/adapter/redis"
	chatapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/domain"
)

type durableRoomStore interface {
	chatapp.RoomStore
	chatapp.MessagePager
	chatapp.UnreadCounter
	RoomSnapshot(ctx context.Context, roomID string) (chatpostgres.LegacyRoomSnapshot, []domain.Message, bool, error)
	ImportRoomState(ctx context.Context, snapshot chatpostgres.LegacyRoomSnapshot) error
}

type cacheRoomStore interface {
	CreateRoom(ctx context.Context, roomID, passengerID, driverID string) error
	AppendWithParticipants(ctx context.Context, message domain.Message) (passengerID, driverID string, err error)
	MessagesIfCached(ctx context.Context, roomID string) ([]domain.Message, bool, error)
	Resolve(ctx context.Context, roomID string) error
	RoomParticipantsIfCached(ctx context.Context, roomID string) (passengerID, driverID string, hit bool, err error)
	IsLockedIfCached(ctx context.Context, roomID string) (locked bool, hit bool, err error)
	MarkRead(ctx context.Context, roomID, userID, through string) error
	WarmToken(ctx context.Context, roomID string) (string, error)
	WarmRoom(ctx context.Context, state chatredis.StoredRoomState) error
	Invalidate(ctx context.Context, roomID string) error
	SnapshotLegacyPersistedRooms(ctx context.Context) ([]chatredis.StoredRoomState, []string, error)
	ExpireKeys(ctx context.Context, keys []string) error
}

type Store struct {
	durable durableRoomStore
	cache   cacheRoomStore
	logger  *slog.Logger
}

type Option func(*Store)

func WithLogger(logger *slog.Logger) Option {
	return func(store *Store) {
		if store != nil && logger != nil {
			store.logger = logger
		}
	}
}

var _ chatapp.RoomStore = (*Store)(nil)

func NewStore(durable durableRoomStore, cache cacheRoomStore, options ...Option) (*Store, error) {
	if durable == nil {
		return nil, errors.New("durable postgresql chat store is required")
	}
	store := &Store{
		durable: durable,
		cache:   cache,
		logger:  slog.Default(),
	}
	for _, option := range options {
		if option != nil {
			option(store)
		}
	}
	return store, nil
}

func (store *Store) CreateRoom(ctx context.Context, roomID, passengerID, driverID string) error {
	if err := store.validate(); err != nil {
		return err
	}
	if err := store.durable.CreateRoom(ctx, roomID, passengerID, driverID); err != nil {
		return err
	}
	if store.cache != nil {
		if err := store.cache.CreateRoom(ctx, roomID, passengerID, driverID); err != nil {
			store.log().WarnContext(ctx, "warm redis chat room failed", "error", err, "room_id", roomID)
		}
	}
	return nil
}

func (store *Store) Append(ctx context.Context, message domain.Message) error {
	_, _, err := store.AppendWithParticipants(ctx, message)
	return err
}

func (store *Store) AppendWithParticipants(ctx context.Context, message domain.Message) (string, string, error) {
	if err := store.validate(); err != nil {
		return "", "", err
	}
	passengerID, driverID, err := store.durable.AppendWithParticipants(ctx, message)
	if err != nil {
		return "", "", err
	}
	if store.cache != nil {
		if _, _, cacheErr := store.cache.AppendWithParticipants(ctx, message); cacheErr != nil {
			if !errors.Is(cacheErr, domain.ErrRoomUnavailable) {
				store.log().WarnContext(ctx, "update redis chat cache after append failed", "error", cacheErr, "room_id", message.RoomID)
			}
			store.invalidateBestEffort(ctx, message.RoomID)
		}
	}
	return passengerID, driverID, nil
}

func (store *Store) Messages(ctx context.Context, roomID string) ([]domain.Message, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	if store.cache != nil {
		messages, hit, err := store.cache.MessagesIfCached(ctx, roomID)
		if err == nil && hit {
			return messages, nil
		}
		if err != nil {
			store.log().WarnContext(ctx, "read redis chat messages failed; falling back to postgresql", "error", err, "room_id", roomID)
		}
	}
	token, canWarm := store.warmToken(ctx, roomID)
	snapshot, messages, found, err := store.durable.RoomSnapshot(ctx, roomID)
	if err != nil {
		return nil, err
	}
	if !found {
		return []domain.Message{}, nil
	}
	if canWarm {
		store.warmSnapshotBestEffort(ctx, snapshot, messages, token)
	}
	return messages, nil
}

// MessagesBefore serves the newest page from the cache like Messages and
// older pages from the database, which keeps the full history.
func (store *Store) MessagesBefore(ctx context.Context, roomID, beforeID string, limit int) ([]domain.Message, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	if beforeID != "" {
		return store.durable.MessagesBefore(ctx, roomID, beforeID, limit)
	}
	messages, err := store.Messages(ctx, roomID)
	if err != nil {
		return nil, err
	}
	return messages[max(0, len(messages)-max(0, limit)):], nil
}

// UnreadSummary counts in the database, which answers from the room index
// without decoding a cached room of messages.
func (store *Store) UnreadSummary(ctx context.Context, roomID, readerID string, after time.Time) (domain.UnreadSummary, error) {
	if err := store.validate(); err != nil {
		return domain.UnreadSummary{}, err
	}
	return store.durable.UnreadSummary(ctx, roomID, readerID, after)
}

// FindMessage reads one row by key; scanning the cached list would decode up
// to a full room of messages for every read receipt and picture download.
func (store *Store) FindMessage(ctx context.Context, roomID, messageID string) (domain.Message, bool, error) {
	if err := store.validate(); err != nil {
		return domain.Message{}, false, err
	}
	return store.durable.FindMessage(ctx, roomID, messageID)
}

func (store *Store) Resolve(ctx context.Context, roomID string) error {
	if err := store.validate(); err != nil {
		return err
	}
	if err := store.durable.Resolve(ctx, roomID); err != nil {
		return err
	}
	if store.cache != nil {
		if err := store.cache.Resolve(ctx, roomID); err != nil {
			store.log().WarnContext(ctx, "lock redis chat cache room failed", "error", err, "room_id", roomID)
			store.invalidateBestEffort(ctx, roomID)
		}
	}
	return nil
}

func (store *Store) RoomParticipants(ctx context.Context, roomID string) (string, string, error) {
	if err := store.validate(); err != nil {
		return "", "", err
	}
	if store.cache != nil {
		passengerID, driverID, hit, err := store.cache.RoomParticipantsIfCached(ctx, roomID)
		if err == nil && hit {
			return passengerID, driverID, nil
		}
		if err != nil {
			store.log().WarnContext(ctx, "read cached chat participants failed; falling back to postgresql", "error", err, "room_id", roomID)
		}
	}
	return store.durable.RoomParticipants(ctx, roomID)
}

func (store *Store) IsMember(ctx context.Context, roomID, userID string) (bool, error) {
	if err := store.validate(); err != nil {
		return false, err
	}
	if userID == "" {
		return false, nil
	}
	passengerID, driverID, err := store.RoomParticipants(ctx, roomID)
	if err != nil {
		return false, err
	}
	return passengerID == userID || driverID == userID, nil
}

func (store *Store) IsLocked(ctx context.Context, roomID string) (bool, error) {
	if err := store.validate(); err != nil {
		return false, err
	}
	if store.cache != nil {
		locked, hit, err := store.cache.IsLockedIfCached(ctx, roomID)
		if err == nil && hit {
			return locked, nil
		}
		if err != nil {
			store.log().WarnContext(ctx, "read cached chat lock failed; falling back to postgresql", "error", err, "room_id", roomID)
		}
	}
	return store.durable.IsLocked(ctx, roomID)
}

func (store *Store) MarkRead(ctx context.Context, roomID, userID, through string) error {
	if err := store.validate(); err != nil {
		return err
	}
	if err := store.durable.MarkRead(ctx, roomID, userID, through); err != nil {
		return err
	}
	if store.cache != nil {
		if err := store.cache.MarkRead(ctx, roomID, userID, through); err != nil {
			store.log().WarnContext(ctx, "update redis chat read watermark failed", "error", err, "room_id", roomID)
			store.invalidateBestEffort(ctx, roomID)
		}
	}
	return nil
}

func (store *Store) MigrateLegacyRedisRooms(ctx context.Context) error {
	if store == nil || store.durable == nil || store.cache == nil {
		return nil
	}
	snapshots, persistedKeys, err := store.cache.SnapshotLegacyPersistedRooms(ctx)
	if err != nil {
		return fmt.Errorf("snapshot legacy redis chat rooms: %w", err)
	}
	for _, snap := range snapshots {
		if strings.TrimSpace(snap.RoomID) == "" || strings.TrimSpace(snap.PassengerID) == "" || strings.TrimSpace(snap.DriverID) == "" {
			continue
		}
		if err := store.durable.ImportRoomState(ctx, chatpostgres.LegacyRoomSnapshot{
			RoomID:               snap.RoomID,
			PassengerID:          snap.PassengerID,
			DriverID:             snap.DriverID,
			Locked:               snap.Locked,
			PassengerReadThrough: snap.PassengerReadThrough,
			DriverReadThrough:    snap.DriverReadThrough,
			Messages:             snap.Messages,
		}); err != nil {
			return fmt.Errorf("import legacy chat room %q into postgresql: %w", snap.RoomID, err)
		}
	}
	if err := store.cache.ExpireKeys(ctx, persistedKeys); err != nil {
		return fmt.Errorf("apply finite ttl to migrated redis chat keys: %w", err)
	}
	return nil
}

// warmToken reports whether a database snapshot taken after this call may
// be written to the cache.
func (store *Store) warmToken(ctx context.Context, roomID string) (string, bool) {
	if store.cache == nil {
		return "", false
	}
	token, err := store.cache.WarmToken(ctx, roomID)
	if err != nil {
		store.log().WarnContext(ctx, "read redis chat cache generation failed", "error", err, "room_id", roomID)
		return "", false
	}
	return token, true
}

func (store *Store) warmSnapshotBestEffort(
	ctx context.Context,
	snapshot chatpostgres.LegacyRoomSnapshot,
	messages []domain.Message,
	token string,
) {
	if err := store.cache.WarmRoom(ctx, chatredis.StoredRoomState{
		RoomID:               snapshot.RoomID,
		PassengerID:          snapshot.PassengerID,
		DriverID:             snapshot.DriverID,
		Locked:               snapshot.Locked,
		HasMessages:          len(messages) > 0,
		PassengerReadThrough: snapshot.PassengerReadThrough,
		DriverReadThrough:    snapshot.DriverReadThrough,
		Messages:             messages,
		Generation:           token,
	}); err != nil {
		store.log().WarnContext(ctx, "warm redis chat cache failed", "error", err, "room_id", snapshot.RoomID)
	}
}

// invalidateBestEffort runs after the database write has committed, so a
// cache that missed that write is dropped rather than left serving it stale.
func (store *Store) invalidateBestEffort(ctx context.Context, roomID string) {
	if err := store.cache.Invalidate(ctx, roomID); err != nil {
		store.log().WarnContext(ctx, "invalidate redis chat cache failed", "error", err, "room_id", roomID)
	}
}

func (store *Store) validate() error {
	if store == nil || store.durable == nil {
		return errors.New("hybrid chat store is not initialized")
	}
	return nil
}

func (store *Store) log() *slog.Logger {
	if store != nil && store.logger != nil {
		return store.logger
	}
	return slog.Default()
}
