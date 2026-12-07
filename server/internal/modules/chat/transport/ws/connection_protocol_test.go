package ws

import (
	"context"
	"encoding/json"
	"errors"
	"net"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	websockethub "github.com/Easy-Bao/DrivingApp/server/internal/platform/ws"
	"github.com/gorilla/websocket"
)

type protocolAuthenticatorStub struct{ identity security.Identity }

func (stub protocolAuthenticatorStub) VerifyIdentity(string) (security.Identity, error) {
	identity := stub.identity
	if identity.ExpiresAt.IsZero() {
		identity.ExpiresAt = time.Now().Add(time.Hour)
	}
	return identity, nil
}

func TestConnectionProtocolReportsClosedRideChatToTheSender(t *testing.T) {
	protocol := NewConnectionProtocol(
		protocolEventSinkStub{err: domain.ErrRoomLocked},
		protocolRoomAuthorizerStub{allowed: true},
	)
	request, err := http.NewRequest(http.MethodGet, "/api/v1/chat/ws?roomId=ride-1", nil)
	if err != nil {
		t.Fatal(err)
	}

	response, err := protocol.HandleMessage(
		context.Background(),
		request,
		security.Identity{Subject: "7"},
		true,
		[]byte(`{"type":"message","text":"hello"}`),
	)
	if err != nil {
		t.Fatal(err)
	}
	var event struct {
		Type   string `json:"type"`
		Reason string `json:"reason"`
	}
	if err := json.Unmarshal(response, &event); err != nil {
		t.Fatal(err)
	}
	if event.Type != "room_locked" || event.Reason != "Chat is closed for this trip." {
		t.Fatalf("closed event = %#v", event)
	}
}

func TestConnectionProtocolEnforcesMessageRateBudget(t *testing.T) {
	sink := &protocolEventSinkStub{messages: make(chan ClientEvent, 10)}
	protocol := NewConnectionProtocol(
		sink,
		protocolRoomAuthorizerStub{allowed: true},
		WithMessageRateLimit(3, time.Minute),
	)
	request, _ := http.NewRequest(http.MethodGet, "/api/v1/chat/ws?roomId=ride-1", nil)
	identity := security.Identity{Subject: "user-1"}

	for i := range 3 {
		resp, err := protocol.HandleMessage(
			context.Background(),
			request,
			identity,
			true,
			[]byte(`{"type":"message","text":"hello"}`),
		)
		if err != nil || resp != nil {
			t.Fatalf("expected message %d allowed, got err=%v resp=%s", i, err, string(resp))
		}
	}

	resp, err := protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte(`{"type":"message","text":"overflow"}`),
	)
	if err != nil {
		t.Fatal(err)
	}
	var errEvent struct {
		Type string `json:"type"`
		Code string `json:"code"`
	}
	if err := json.Unmarshal(resp, &errEvent); err != nil {
		t.Fatal(err)
	}
	if errEvent.Code != "rate_limit_exceeded" {
		t.Fatalf("expected rate_limit_exceeded, got %#v", errEvent)
	}
	if len(sink.messages) != 3 {
		t.Fatalf("sink received %d messages, want 3", len(sink.messages))
	}
}

func TestConnectionProtocolCoalescesRedundantTypingEvents(t *testing.T) {
	sink := &protocolEventSinkStub{messages: make(chan ClientEvent, 10)}
	protocol := NewConnectionProtocol(
		sink,
		protocolRoomAuthorizerStub{allowed: true},
		WithTypingRateLimit(10, time.Minute, 2*time.Second),
	)
	request, _ := http.NewRequest(http.MethodGet, "/api/v1/chat/ws?roomId=ride-1", nil)
	identity := security.Identity{Subject: "user-1"}

	resp, err := protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte(`{"type":"typing","is_typing":true}`),
	)
	if err != nil || resp != nil {
		t.Fatalf("first typing event failed: %v, %s", err, string(resp))
	}
	if len(sink.messages) != 1 {
		t.Fatalf("sink received %d events, want 1", len(sink.messages))
	}

	resp, err = protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte(`{"type":"typing","is_typing":true}`),
	)
	if err != nil || resp != nil {
		t.Fatalf("duplicate typing event failed: %v, %s", err, string(resp))
	}
	if len(sink.messages) != 1 {
		t.Fatalf("redundant typing event was not coalesced, sink count = %d", len(sink.messages))
	}

	resp, err = protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte(`{"type":"typing","is_typing":false}`),
	)
	if err != nil || resp != nil {
		t.Fatalf("typing state change failed: %v, %s", err, string(resp))
	}
	if len(sink.messages) != 2 {
		t.Fatalf("typing state change was not forwarded, sink count = %d", len(sink.messages))
	}
}

func TestConnectionProtocolStripsUnicodeFoldedSpoofedFields(t *testing.T) {
	sink := &protocolEventSinkStub{messages: make(chan ClientEvent, 2)}
	protocol := NewConnectionProtocol(sink, protocolRoomAuthorizerStub{allowed: true})
	request, err := http.NewRequest(http.MethodGet, "/api/v1/chat/ws?roomId=303", nil)
	if err != nil {
		t.Fatal(err)
	}
	identity := security.Identity{Subject: "7", Role: "passenger"}

	reply, err := protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte("{\"type\":\"message\",\"text\":\"hello\",\"\u017fender_id\":\"8\",\"SENDER_ID\":\"8\"}"),
	)
	if err != nil || len(reply) != 0 {
		t.Fatalf("HandleMessage(message) = (%s, %v), want nil", reply, err)
	}
	decodedMsg := <-sink.messages
	if decodedMsg.SenderID != "7" || decodedMsg.RoomID != "303" || decodedMsg.Text != "hello" {
		t.Fatalf("decoded message = %#v", decodedMsg)
	}

	reply, err = protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte("{\"type\":\"typing\",\"is_typing\":true,\"i\u017f_typing\":false,\"\u017fender_id\":\"8\"}"),
	)
	if err != nil || len(reply) != 0 {
		t.Fatalf("HandleMessage(typing) = (%s, %v), want nil", reply, err)
	}
	decodedTyping := <-sink.messages
	if decodedTyping.RoomID != "303" || decodedTyping.SenderID != "7" || !decodedTyping.IsTyping || !decodedTyping.HasTyping {
		t.Fatalf("decoded typing = %#v", decodedTyping)
	}
}

func TestChatLimiterAllowsStopTypingWhenThrottledAndCapsMemory(t *testing.T) {
	now := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	limiter := newChatLimiter()
	limiter.now = func() time.Time { return now }
	limiter.typingLimit = 1
	limiter.typingWindow = time.Minute
	limiter.typingCooldown = 2 * time.Second

	if !limiter.allowTyping("room-1", "user-1", true) {
		t.Fatal("first typing=true should be allowed")
	}
	if !limiter.allowTyping("room-1", "user-1", false) {
		t.Fatal("stop-typing transition from typing=true must bypass throttle")
	}
	if limiter.allowTyping("room-1", "user-1", false) {
		t.Fatal("duplicate typing=false should be blocked")
	}
	if limiter.allowTyping("room-1", "user-1", true) {
		t.Fatal("subsequent typing=true should remain throttled")
	}

	limiter.maxEntries = 3
	for i := range 10 {
		now = now.Add(time.Second)
		limiter.allowMessage("room-"+string(rune('a'+i)), "user-1")
	}
	if got := len(limiter.budgets); got > 3 {
		t.Fatalf("limiter.budgets length = %d, want <= 3", got)
	}
}

type protocolRoomAuthorizerStub struct {
	allowed bool
	err     error
}

func (stub protocolRoomAuthorizerStub) CanAccessRoom(context.Context, string, string) (bool, error) {
	return stub.allowed, stub.err
}

type protocolEventSinkStub struct {
	messages chan ClientEvent
	err      error
}

func (stub protocolEventSinkStub) Handle(_ context.Context, event ClientEvent) error {
	if stub.err != nil {
		return stub.err
	}
	if stub.messages != nil {
		stub.messages <- event
	}
	return nil
}

type protocolTestServer struct {
	url    string
	server *http.Server
}

func (server *protocolTestServer) Close() error {
	return server.server.Close()
}

func newProtocolTestServer(t *testing.T, handler http.Handler) *protocolTestServer {
	t.Helper()
	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("listen for websocket test server: %v", err)
	}
	server := &http.Server{Handler: handler}
	go func() { _ = server.Serve(listener) }()
	return &protocolTestServer{url: "http://" + listener.Addr().String(), server: server}
}

func TestConnectionProtocolResolvesOnlyAuthorizedRoomTopics(t *testing.T) {
	identity := security.Identity{Subject: "7", Role: "passenger"}

	tests := []struct {
		name       string
		path       string
		authorizer RoomAuthorizer
		wantTopic  string
		wantStatus int
	}{
		{
			name:       "authorized room",
			path:       "/api/v1/chat/ws?roomId=ride-1",
			authorizer: protocolRoomAuthorizerStub{allowed: true},
			wantTopic:  "room:ride-1",
		},
		{
			name:       "missing room",
			path:       "/api/v1/chat/ws",
			authorizer: protocolRoomAuthorizerStub{allowed: true},
			wantStatus: http.StatusBadRequest,
		},
		{
			name:       "invalid room identifier",
			path:       "/api/v1/chat/ws?roomId=%20ride-1",
			authorizer: protocolRoomAuthorizerStub{allowed: true},
			wantStatus: http.StatusBadRequest,
		},
		{
			name:       "room access denied",
			path:       "/api/v1/chat/ws?roomId=ride-1",
			authorizer: protocolRoomAuthorizerStub{allowed: false},
			wantStatus: http.StatusForbidden,
		},
		{
			name:       "room authorizer unavailable",
			path:       "/api/v1/chat/ws?roomId=ride-1",
			wantStatus: http.StatusServiceUnavailable,
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			protocol := NewConnectionProtocol(nil, test.authorizer)
			request, err := http.NewRequest(http.MethodGet, test.path, nil)
			if err != nil {
				t.Fatal(err)
			}
			topics, err := protocol.ResolveTopics(context.Background(), request, identity)
			if test.wantStatus != 0 {
				handshakeError, ok := errors.AsType[*websockethub.HandshakeError](err)
				if !ok {
					t.Fatalf("ResolveTopics() error = %v, want handshake error", err)
				}
				if handshakeError.StatusCode != test.wantStatus {
					t.Fatalf("handshake status = %d, want %d", handshakeError.StatusCode, test.wantStatus)
				}
				return
			}
			if err != nil {
				t.Fatalf("ResolveTopics() error = %v", err)
			}
			if len(topics) != 1 || topics[0] != test.wantTopic {
				t.Fatalf("ResolveTopics() = %#v, want [%q]", topics, test.wantTopic)
			}
		})
	}
}

func TestConnectionProtocolCanonicalizesTypingIdentity(t *testing.T) {
	messages := make(chan ClientEvent, 1)
	protocol := NewConnectionProtocol(protocolEventSinkStub{messages: messages}, nil)
	request, err := http.NewRequest(http.MethodGet, "/api/v1/chat/ws?roomId=303", nil)
	if err != nil {
		t.Fatal(err)
	}
	identity := security.Identity{Subject: "7", Role: "driver"}

	reply, err := protocol.HandleMessage(
		context.Background(),
		request,
		identity,
		true,
		[]byte(`{"type":"typing","isTyping":true,"sender_id":"attacker","room_id":"other"}`),
	)
	if err != nil || len(reply) != 0 {
		t.Fatalf("HandleMessage() = (%q, %v), want no reply and no error", reply, err)
	}

	received := <-messages
	if received.RoomID != "303" || received.SenderID != "7" || !received.IsTyping || !received.HasTyping {
		t.Fatalf("canonical typing event = %#v", received)
	}
}

func TestConnectionProtocolRejectsInvalidAndFailedMessages(t *testing.T) {
	request, err := http.NewRequest(http.MethodGet, "/api/v1/chat/ws?roomId=303", nil)
	if err != nil {
		t.Fatal(err)
	}
	identity := security.Identity{Subject: "7", Role: "passenger"}

	tests := []struct {
		name     string
		protocol *ConnectionProtocol
		isText   bool
		message  []byte
		want     string
	}{
		{
			name:     "binary frame",
			protocol: NewConnectionProtocol(protocolEventSinkStub{}, nil),
			message:  []byte(`{"type":"message","text":"hello"}`),
			want:     `{"type":"error","code":"invalid_event","reason":"invalid event","message":"invalid event"}`,
		},
		{
			name:     "unsupported event",
			protocol: NewConnectionProtocol(protocolEventSinkStub{}, nil),
			isText:   true,
			message:  []byte(`{"type":"location"}`),
			want:     `{"type":"error","code":"invalid_event","reason":"invalid event","message":"invalid event"}`,
		},
		{
			name: "event service failure",
			protocol: NewConnectionProtocol(protocolEventSinkStub{
				err: errors.New("room is locked"),
			}, nil),
			isText:  true,
			message: []byte(`{"type":"message","text":"hello"}`),
			want:    `{"type":"error","code":"event_rejected","reason":"event rejected","message":"event rejected"}`,
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			reply, err := test.protocol.HandleMessage(context.Background(), request, identity, test.isText, test.message)
			if err != nil {
				t.Fatalf("HandleMessage() error = %v", err)
			}
			if string(reply) != test.want {
				t.Fatalf("HandleMessage() reply = %s, want %s", reply, test.want)
			}
		})
	}
}

func TestChatCompatibilityEndpointUsesSharedWebSocketEngine(t *testing.T) {
	hub := websockethub.NewHub()
	messages := make(chan ClientEvent, 1)
	protocol := NewConnectionProtocol(
		protocolEventSinkStub{messages: messages},
		protocolRoomAuthorizerStub{allowed: true},
	)
	handler := websockethub.NewHandler(websockethub.HandlerDependencies{
		Hub:           hub,
		Authenticator: protocolAuthenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}},
		Protocol:      protocol,
	})
	server := newProtocolTestServer(t, handler)
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.url, "http") + "/api/v1/chat/ws?roomId=303"
	connection, response, err := websocket.DefaultDialer.Dial(
		url,
		http.Header{"Authorization": []string{"Bearer valid"}},
	)
	if err != nil {
		if response != nil {
			t.Fatalf("dial status = %d, error = %v", response.StatusCode, err)
		}
		t.Fatal(err)
	}
	defer connection.Close()

	envelope, err := event.New(
		"chat-event-1",
		event.ChatMessageCreated,
		time.Now().UTC(),
		event.Scope{RoomID: "303"},
		map[string]any{
			"sender_id":  "9",
			"text":       "On my way",
			"created_at": "2026-10-10T10:00:00Z",
		},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(envelope)

	if err := connection.SetReadDeadline(time.Now().Add(time.Second)); err != nil {
		t.Fatal(err)
	}
	var outbound map[string]any
	if err := connection.ReadJSON(&outbound); err != nil {
		t.Fatalf("read compatibility chat event: %v", err)
	}
	if outbound["type"] != "message" || outbound["id"] != "chat-event-1" ||
		outbound["room_id"] != "303" || outbound["sender_id"] != "9" || outbound["text"] != "On my way" {
		t.Fatalf("compatibility message = %#v", outbound)
	}

	if err := connection.WriteJSON(map[string]any{
		"type":      "typing",
		"is_typing": true,
		"sender_id": "attacker",
		"room_id":   "other",
	}); err != nil {
		t.Fatalf("write compatibility typing event: %v", err)
	}
	select {
	case inbound := <-messages:
		if inbound.RoomID != "303" || inbound.SenderID != "7" || !inbound.IsTyping || !inbound.HasTyping {
			t.Fatalf("canonical inbound chat event = %#v", inbound)
		}
	case <-time.After(time.Second):
		t.Fatal("shared websocket engine did not forward chat input to the protocol")
	}
}

func TestChatMessageEventsGiveAFetchPathNotTheStorageKey(t *testing.T) {
	protocol := &ConnectionProtocol{}
	cases := map[string]map[string]any{
		"current event": {"sender_id": "9", "has_image": true, "text": "", "created_at": "2026-10-10T10:00:00Z"},
		"older event":   {"sender_id": "9", "image_key": "minio/v1/abc", "text": "", "created_at": "2026-10-10T10:00:00Z"},
	}
	for name, payload := range cases {
		t.Run(name, func(t *testing.T) {
			envelope, err := event.New("message-1", event.ChatMessageCreated, time.Now().UTC(), event.Scope{RoomID: "303"}, payload)
			if err != nil {
				t.Fatalf("New() error = %v", err)
			}
			encoded, err := protocol.EncodeEnvelope(envelope)
			if err != nil {
				t.Fatalf("EncodeEnvelope() error = %v", err)
			}
			if strings.Contains(string(encoded), "minio/") {
				t.Fatalf("event carries the storage key: %s", encoded)
			}
			var outbound map[string]any
			if err := json.Unmarshal(encoded, &outbound); err != nil {
				t.Fatal(err)
			}
			const want = "/api/v1/chat/rooms/303/messages/message-1/image"
			if outbound["has_image"] != true || outbound["image_url"] != want || outbound["image_key"] != want {
				t.Fatalf("image fields = %#v", outbound)
			}
		})
	}
}

func TestChatMessageEventsEchoTheSendersClientMessageID(t *testing.T) {
	protocol := &ConnectionProtocol{}
	envelope, err := event.New("message-1", event.ChatMessageCreated, time.Now().UTC(), event.Scope{RoomID: "303"}, map[string]any{
		"client_message_id": "c-1", "sender_id": "9", "text": "Ok", "created_at": "2026-10-10T10:00:00Z",
	})
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	encoded, err := protocol.EncodeEnvelope(envelope)
	if err != nil {
		t.Fatalf("EncodeEnvelope() error = %v", err)
	}
	var outbound map[string]any
	if err := json.Unmarshal(encoded, &outbound); err != nil {
		t.Fatal(err)
	}
	if outbound["client_message_id"] != "c-1" || outbound["id"] != "message-1" {
		t.Fatalf("outbound = %#v", outbound)
	}
}
