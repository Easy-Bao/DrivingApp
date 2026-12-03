// Package event defines the versioned, transport-neutral messages exchanged
// between the application modules and realtime clients.
package event

import (
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"encoding/json/jsontext"
	jsonv2 "encoding/json/v2"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"sync"
	"time"
)

const CurrentVersion = 1

const _maxIdentifierLength = 128

type identifierRequirement uint8

const (
	_identifierOptional identifierRequirement = iota + 1
	_identifierRequired
)

// DriverPoolTopic fans out open ride offers to authenticated driver streams.
const DriverPoolTopic = "driver-pool"

type Type string

const (
	RideOfferCreated         Type = "ride.offer.created"
	RideOfferUpdated         Type = "ride.offer.updated"
	RideMatched              Type = "ride.matched"
	RideStatusChanged        Type = "ride.status.changed"
	DriverLocationUpdated    Type = "driver.location.updated"
	PassengerLocationUpdated Type = "passenger.location.updated"
	ChatMessageCreated       Type = "chat.message.created"
	ChatMessagesRead         Type = "chat.messages.read"
	ChatTypingChanged        Type = "chat.typing.changed"
	PresenceUpdated          Type = "presence.updated"
)

// Scope contains the server-authorized identifiers used to route an event.
// A single event can address more than one scope, for example a ride and its
// assigned driver.
type Scope struct {
	RideID      string `json:"ride_id,omitempty"`
	RoomID      string `json:"room_id,omitempty"`
	DriverID    string `json:"driver_id,omitempty"`
	PassengerID string `json:"passenger_id,omitempty"`
	DriverPool  bool   `json:"driver_pool,omitempty"`
}

// Envelope is the common contract held only transiently by realtime delivery
// and forwarded to connected clients. The authoritative state remains in the
// ride and location stores and is recovered through REST snapshots.
type Envelope struct {
	ID         string          `json:"id"`
	Version    int             `json:"version"`
	Type       Type            `json:"type"`
	OccurredAt time.Time       `json:"occurred_at"`
	Scope      Scope           `json:"scope"`
	Payload    json.RawMessage `json:"payload"`

	// encodings is shared by every copy of an envelope prepared for fan-out,
	// so a broadcast is encoded once rather than once per recipient.
	encodings *sharedEncodings
}

type sharedEncodings struct {
	mutex   sync.Mutex
	results map[any]encodedResult
}

type encodedResult struct {
	data []byte
	err  error
}

// WithSharedEncoding returns a copy whose EncodeOnce results are shared by
// every further copy of it.
func (envelope Envelope) WithSharedEncoding() Envelope {
	envelope.encodings = &sharedEncodings{}
	return envelope
}

// EncodeOnce returns encode's result for this envelope, computing it only
// once per key across copies made after WithSharedEncoding. Callers must not
// modify the returned bytes. Without a shared encoding it simply encodes.
func (envelope Envelope) EncodeOnce(
	key any,
	encode func(Envelope) ([]byte, error),
) ([]byte, error) {
	shared := envelope.encodings
	if shared == nil {
		return encode(envelope)
	}
	shared.mutex.Lock()
	defer shared.mutex.Unlock()
	if result, ok := shared.results[key]; ok {
		return result.data, result.err
	}
	data, err := encode(envelope)
	if shared.results == nil {
		shared.results = make(map[any]encodedResult, 1)
	}
	shared.results[key] = encodedResult{data: data, err: err}
	return data, err
}

// NewID produces a transport-safe identifier for deduplicating transient
// event delivery. If the operating system random source is unavailable, the
// timestamp fallback still preserves the authoritative REST recovery path.
func NewID() string {
	var bytes [16]byte
	if _, err := rand.Read(bytes[:]); err == nil {
		return hex.EncodeToString(bytes[:])
	}
	return strconv.FormatInt(time.Now().UnixNano(), 10)
}

func New(id string, eventType Type, occurredAt time.Time, scope Scope, payload map[string]any) (Envelope, error) {
	encodedPayload, err := jsonv2.Marshal(payload)
	if err != nil {
		return Envelope{}, fmt.Errorf("marshal realtime event payload: %w", err)
	}

	envelope := Envelope{
		ID:         id,
		Version:    CurrentVersion,
		Type:       eventType,
		OccurredAt: occurredAt.UTC(),
		Scope:      scope,
		Payload:    encodedPayload,
	}
	if err := envelope.Validate(); err != nil {
		return Envelope{}, err
	}
	return envelope, nil
}

func Decode(data []byte) (Envelope, error) {
	var envelope Envelope
	if err := jsonv2.Unmarshal(data, &envelope); err != nil {
		return Envelope{}, fmt.Errorf("decode realtime event: %w", err)
	}
	if err := envelope.Validate(); err != nil {
		return Envelope{}, err
	}
	return envelope, nil
}

func (envelope Envelope) Encode() ([]byte, error) {
	if err := envelope.Validate(); err != nil {
		return nil, err
	}
	encoded, err := jsonv2.Marshal(envelope)
	if err != nil {
		return nil, fmt.Errorf("encode realtime event: %w", err)
	}
	return encoded, nil
}

func (envelope Envelope) Validate() error {
	if err := validateIdentifier("event id", envelope.ID, _identifierRequired); err != nil {
		return err
	}
	if envelope.Version != CurrentVersion {
		return fmt.Errorf("unsupported realtime event version: %d", envelope.Version)
	}
	if !envelope.Type.valid() {
		return fmt.Errorf("unsupported realtime event type: %q", envelope.Type)
	}
	if envelope.OccurredAt.IsZero() {
		return errors.New("realtime event timestamp is required")
	}
	if err := envelope.Scope.Validate(); err != nil {
		return err
	}
	if err := validatePayload(envelope.Payload); err != nil {
		return err
	}
	return nil
}

func (scope Scope) Validate() error {
	identifiers := []struct {
		name  string
		value string
	}{
		{name: "ride id", value: scope.RideID},
		{name: "room id", value: scope.RoomID},
		{name: "driver id", value: scope.DriverID},
		{name: "passenger id", value: scope.PassengerID},
	}

	hasScope := scope.DriverPool
	for _, identifier := range identifiers {
		if identifier.value == "" {
			continue
		}
		hasScope = true
		if err := validateIdentifier(identifier.name, identifier.value, _identifierOptional); err != nil {
			return err
		}
	}
	if !hasScope {
		return errors.New("realtime event scope is required")
	}
	return nil
}

// Topics returns the internal fan-out destinations for an already validated
// event. Topic names are never accepted from mobile clients.
func (envelope Envelope) Topics() []string {
	topics := make([]string, 0, 5)
	if envelope.Scope.RideID != "" {
		topics = append(topics, "ride:"+envelope.Scope.RideID)
	}
	if envelope.Scope.RoomID != "" {
		topics = append(topics, "room:"+envelope.Scope.RoomID)
	}
	if envelope.Scope.DriverID != "" {
		topics = append(topics, "driver:"+envelope.Scope.DriverID)
	}
	if envelope.Scope.PassengerID != "" {
		topics = append(topics, "passenger:"+envelope.Scope.PassengerID)
	}
	if envelope.Scope.DriverPool {
		topics = append(topics, DriverPoolTopic)
	}
	return topics
}

func DriverTopic(driverID string) (string, error) {
	if err := validateIdentifier("driver id", driverID, _identifierRequired); err != nil {
		return "", err
	}
	return "driver:" + driverID, nil
}

func PassengerTopic(passengerID string) (string, error) {
	if err := validateIdentifier("passenger id", passengerID, _identifierRequired); err != nil {
		return "", err
	}
	return "passenger:" + passengerID, nil
}

func RoomTopic(roomID string) (string, error) {
	if err := validateIdentifier("room id", roomID, _identifierRequired); err != nil {
		return "", err
	}
	return "room:" + roomID, nil
}

// Droppable reports whether events of this type are frequent and superseded
// by the next one, so they may be dropped under load. Chat messages are never
// droppable: clients reload history only after a reconnect, so a lost message
// would stay missing.
func (eventType Type) Droppable() bool {
	switch eventType {
	case DriverLocationUpdated,
		PassengerLocationUpdated,
		ChatMessagesRead,
		ChatTypingChanged,
		PresenceUpdated:
		return true
	default:
		return false
	}
}

func (eventType Type) valid() bool {
	switch eventType {
	case RideOfferCreated,
		RideOfferUpdated,
		RideMatched,
		RideStatusChanged,
		DriverLocationUpdated,
		PassengerLocationUpdated,
		ChatMessageCreated,
		ChatTypingChanged,
		ChatMessagesRead,
		PresenceUpdated:
		return true
	default:
		return false
	}
}

func validateIdentifier(name, value string, requirement identifierRequirement) error {
	trimmed := strings.TrimSpace(value)
	if trimmed == "" {
		if requirement == _identifierRequired {
			return fmt.Errorf("%s is required", name)
		}
		return nil
	}
	if value != trimmed {
		return fmt.Errorf("%s must not contain leading or trailing whitespace", name)
	}
	if len(value) > _maxIdentifierLength {
		return fmt.Errorf("%s exceeds %d characters", name, _maxIdentifierLength)
	}
	return nil
}

func validatePayload(payload json.RawMessage) error {
	trimmed := strings.TrimSpace(string(payload))
	if len(trimmed) == 0 || !jsontext.Value(payload).IsValid() {
		return errors.New("realtime event payload must be valid JSON")
	}
	// IsValid already rejects malformed JSON and duplicate member names, so
	// the payload does not need to be decoded a second time.
	if jsontext.Value(payload).Kind() != jsontext.KindBeginObject {
		return errors.New("realtime event payload must be a JSON object")
	}
	return nil
}
