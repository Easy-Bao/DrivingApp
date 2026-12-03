package event

import (
	"encoding/json"
	"strings"
	"testing"
	"time"
)

func TestEnvelopeEncodeDecodeRoundTrip(t *testing.T) {
	t.Parallel()

	envelope, err := New(
		"event-1",
		RideOfferCreated,
		time.Date(2026, time.August, 10, 12, 0, 0, 0, time.FixedZone("PHT", 8*60*60)),
		Scope{RideID: "ride-1", DriverID: "driver-1"},
		map[string]any{"offer_id": "offer-1", "fare_amount": 12000},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}

	encoded, err := envelope.Encode()
	if err != nil {
		t.Fatalf("Encode() error = %v", err)
	}
	decoded, err := Decode(encoded)
	if err != nil {
		t.Fatalf("Decode() error = %v", err)
	}
	if decoded.ID != envelope.ID || decoded.Type != envelope.Type || decoded.Scope != envelope.Scope {
		t.Fatalf("decoded envelope = %#v, want %#v", decoded, envelope)
	}
	if !decoded.OccurredAt.Equal(envelope.OccurredAt) {
		t.Fatalf("occurred at = %v, want %v", decoded.OccurredAt, envelope.OccurredAt)
	}
}

func TestEnvelopeRejectsInvalidContractValues(t *testing.T) {
	t.Parallel()

	validTimestamp := time.Date(2026, time.August, 10, 10, 0, 0, 0, time.UTC)
	testCases := []struct {
		name     string
		envelope Envelope
		want     string
	}{
		{
			name: "unsupported version",
			envelope: Envelope{
				ID:         "event-1",
				Version:    2,
				Type:       RideMatched,
				OccurredAt: validTimestamp,
				Scope:      Scope{RideID: "ride-1"},
				Payload:    []byte(`{}`),
			},
			want: "version",
		},
		{
			name: "unsupported event type",
			envelope: Envelope{
				ID:         "event-1",
				Version:    CurrentVersion,
				Type:       "ride.deleted",
				OccurredAt: validTimestamp,
				Scope:      Scope{RideID: "ride-1"},
				Payload:    []byte(`{}`),
			},
			want: "type",
		},
		{
			name: "missing scope",
			envelope: Envelope{
				ID:         "event-1",
				Version:    CurrentVersion,
				Type:       RideMatched,
				OccurredAt: validTimestamp,
				Payload:    []byte(`{}`),
			},
			want: "scope",
		},
		{
			name: "array payload",
			envelope: Envelope{
				ID:         "event-1",
				Version:    CurrentVersion,
				Type:       RideMatched,
				OccurredAt: validTimestamp,
				Scope:      Scope{RideID: "ride-1"},
				Payload:    []byte(`[]`),
			},
			want: "payload",
		},
	}

	for _, testCase := range testCases {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			if err := testCase.envelope.Validate(); err == nil || !strings.Contains(err.Error(), testCase.want) {
				t.Fatalf("Validate() error = %v, want containing %q", err, testCase.want)
			}
		})
	}
}

func TestEnvelopeTopicsAreDerivedFromValidatedScope(t *testing.T) {
	t.Parallel()

	envelope, err := New(
		"event-1",
		RideMatched,
		time.Now().UTC(),
		Scope{RideID: "ride-1", DriverID: "driver-1", PassengerID: "passenger-1"},
		map[string]any{},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}

	got := envelope.Topics()
	want := []string{"ride:ride-1", "driver:driver-1", "passenger:passenger-1"}
	if strings.Join(got, ",") != strings.Join(want, ",") {
		t.Fatalf("Topics() = %v, want %v", got, want)
	}
}

func TestRoomTopicRequiresAValidIdentifier(t *testing.T) {
	t.Parallel()

	topic, err := RoomTopic("ride-1")
	if err != nil {
		t.Fatalf("RoomTopic() error = %v", err)
	}
	if topic != "room:ride-1" {
		t.Fatalf("RoomTopic() = %q, want room:ride-1", topic)
	}
	if _, err := RoomTopic(" room-1 "); err == nil {
		t.Fatal("RoomTopic() accepted an identifier with surrounding whitespace")
	}
}

func TestChatTypingChangedIsAValidRoomEvent(t *testing.T) {
	t.Parallel()

	if _, err := New(
		"typing-event-1",
		ChatTypingChanged,
		time.Now().UTC(),
		Scope{RoomID: "room-1"},
		map[string]any{"sender_id": "driver-1", "is_typing": true},
	); err != nil {
		t.Fatalf("New() error = %v", err)
	}
}

func TestDecodeRejectsDuplicateObjectMembers(t *testing.T) {
	t.Parallel()

	_, err := Decode([]byte(`{
        "id":"event-1",
        "version":1,
        "type":"ride.status.changed",
        "occurred_at":"2026-08-10T10:00:00.000Z",
        "scope":{"ride_id":"ride-1"},
        "payload":{"status":"accepted","status":"completed"}
    }`))
	if err == nil {
		t.Fatal("Decode() error = nil, want duplicate-member error")
	}
}

func TestValidateRejectsDuplicatePayloadMembers(t *testing.T) {
	envelope := Envelope{
		ID:         "event-1",
		Version:    CurrentVersion,
		Type:       RideStatusChanged,
		OccurredAt: time.Unix(1, 0).UTC(),
		Scope:      Scope{RideID: "7"},
		Payload:    json.RawMessage(`{"status":"assigned","status":"cancelled"}`),
	}

	if err := envelope.Validate(); err == nil {
		t.Fatal("expected a payload with duplicate members to be rejected")
	}
}

func TestEncodeOnceSharesResultAcrossCopies(t *testing.T) {
	envelope, err := New("event-1", RideStatusChanged, time.Unix(1, 0), Scope{RideID: "7"}, map[string]any{"status": "assigned"})
	if err != nil {
		t.Fatal(err)
	}
	shared := envelope.WithSharedEncoding()
	first, second := shared, shared
	calls := 0
	encode := func(value Envelope) ([]byte, error) {
		calls++
		return value.Encode()
	}

	a, _ := first.EncodeOnce("socket", encode)
	b, _ := second.EncodeOnce("socket", encode)

	if calls != 1 || string(a) != string(b) {
		t.Fatalf("calls = %d, want 1 shared encoding", calls)
	}
	if _, _ = envelope.EncodeOnce("socket", encode); calls != 2 {
		t.Fatalf("an unshared envelope should encode on every call")
	}
}
