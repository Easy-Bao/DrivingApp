package ws

import (
	"bytes"
	"encoding/json"
	"errors"
	"log/slog"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/gorilla/websocket"
)

type authenticatorStub struct {
	identity security.Identity
	err      error
}

type testHTTPServer struct {
	URL    string
	server *http.Server
}

func (server *testHTTPServer) Close() error {
	return server.server.Close()
}

func newIPv4TestServer(t *testing.T, handler http.Handler) *testHTTPServer {
	t.Helper()

	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("listen for test server: %v", err)
	}
	httpServer := &http.Server{Handler: handler}
	go func() {
		_ = httpServer.Serve(listener)
	}()
	return &testHTTPServer{
		URL:    "http://" + listener.Addr().String(),
		server: httpServer,
	}
}

func (stub authenticatorStub) VerifyIdentity(string) (security.Identity, error) {
	identity := stub.identity
	if identity.ExpiresAt.IsZero() {
		identity.ExpiresAt = time.Now().Add(time.Hour)
	}
	return identity, stub.err
}

func newTestHandler(
	hub *Hub,
	authenticator IdentityAuthenticator,
	options ...HandlerOption,
) *Handler {
	return NewHandler(HandlerDependencies{Hub: hub, Authenticator: authenticator}, options...)
}

func TestHandlerConfiguresAllowedOrigins(t *testing.T) {
	handler := newTestHandler(
		NewHub(),
		authenticatorStub{},
		WithAllowedOrigins([]string{" https://app.example "}),
	)

	allowedRequest := httptest.NewRequest(http.MethodGet, "/api/v1/realtime/ws", nil)
	allowedRequest.Header.Set("Origin", "https://app.example")
	if !handler.originAllowed(allowedRequest) {
		t.Fatal("configured origin was rejected")
	}

	untrustedRequest := httptest.NewRequest(http.MethodGet, "/api/v1/realtime/ws", nil)
	untrustedRequest.Header.Set("Origin", "https://untrusted.example")
	if handler.originAllowed(untrustedRequest) {
		t.Fatal("untrusted origin was accepted")
	}
}

func TestHandlerStreamsEventsOnlyToTheVerifiedIdentity(t *testing.T) {
	hub := NewHub()
	var logOutput bytes.Buffer
	logger := slog.New(
		slog.NewJSONHandler(
			&logOutput,
			&slog.HandlerOptions{Level: slog.LevelDebug},
		),
	)
	handler := newTestHandler(
		hub,
		authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}},
		WithLogger(logger),
	)
	server := newIPv4TestServer(t, middleware.RequestID(handler))
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.URL, "http")
	connection, _, err := websocket.DefaultDialer.Dial(
		url,
		http.Header{
			"Authorization": []string{"Bearer valid"},
			"X-Request-ID":  []string{"correlation-1"},
		},
	)
	if err != nil {
		t.Fatalf("Dial() error = %v", err)
	}
	defer connection.Close()

	envelope, err := event.New(
		"event-1",
		event.RideMatched,
		time.Now().UTC(),
		event.Scope{DriverID: "7"},
		map[string]any{"ride_id": "ride-1"},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(envelope)

	_ = connection.SetReadDeadline(time.Now().Add(time.Second))
	var received event.Envelope
	if err := connection.ReadJSON(&received); err != nil {
		t.Fatalf("ReadJSON() error = %v", err)
	}
	if received.ID != envelope.ID || received.Scope.DriverID != "7" {
		t.Fatalf("received event = %#v", received)
	}
	if err := connection.Close(); err != nil {
		t.Fatalf("Close() error = %v", err)
	}
	deadline := time.Now().Add(time.Second)
	for hub.topicSubscriberCount("driver:7") != 0 && time.Now().Before(deadline) {
		time.Sleep(10 * time.Millisecond)
	}
	if hub.topicSubscriberCount("driver:7") != 0 {
		t.Fatal("subscription remained after closing the event connection")
	}
	var logEntry map[string]any
	if err := json.Unmarshal(logOutput.Bytes(), &logEntry); err != nil {
		t.Fatalf("decode websocket connection log: %v", err)
	}
	if logEntry["request_id"] != "correlation-1" {
		t.Fatalf("request_id = %v, want correlation-1", logEntry["request_id"])
	}
	if logEntry["events_sent"] != float64(1) {
		t.Fatalf("events_sent = %v, want 1", logEntry["events_sent"])
	}
	if logEntry["role"] != "driver" {
		t.Fatalf("role = %v, want driver", logEntry["role"])
	}
	logOutputString := logOutput.String()
	if strings.Contains(logOutputString, "ride-1") ||
		strings.Contains(logOutputString, "Subject") {
		t.Fatal("websocket payload or user identity was included in the connection log")
	}
}

func TestHandlerDeliversQueuedEventsBeforeGoingAway(t *testing.T) {
	hub := NewHub()
	handler := newTestHandler(
		hub,
		authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}},
	)
	server := newIPv4TestServer(t, handler)
	t.Cleanup(func() { _ = server.Close() })
	connection, _, err := websocket.DefaultDialer.Dial(
		"ws"+strings.TrimPrefix(server.URL, "http"),
		http.Header{"Authorization": {"Bearer valid"}},
	)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = connection.Close() })
	if err := connection.SetReadDeadline(time.Now().Add(2 * time.Second)); err != nil {
		t.Fatal(err)
	}
	envelope, err := event.New(
		"final-event",
		event.RideMatched,
		time.Now().UTC(),
		event.Scope{DriverID: "7"},
		map[string]any{"ride_id": "ride-1"},
	)
	if err != nil {
		t.Fatal(err)
	}
	hub.Publish(envelope)
	hub.Close()

	var received event.Envelope
	if err := connection.ReadJSON(&received); err != nil || received.ID != envelope.ID {
		t.Fatalf("final event = %q, error = %v", received.ID, err)
	}
	if _, _, err := connection.ReadMessage(); !websocket.IsCloseError(err, websocket.CloseGoingAway) {
		t.Fatalf("close error = %v, want going away", err)
	}
}

func TestHandlerStreamsOpenOffersToVerifiedDrivers(t *testing.T) {
	hub := NewHub()
	handler := newTestHandler(hub, authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}})
	server := newIPv4TestServer(t, handler)
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.URL, "http")
	connection, _, err := websocket.DefaultDialer.Dial(url, http.Header{"Authorization": []string{"Bearer valid"}})
	if err != nil {
		t.Fatalf("Dial() error = %v", err)
	}
	defer connection.Close()

	envelope, err := event.New(
		"event-open-offer",
		event.RideOfferCreated,
		time.Now().UTC(),
		event.Scope{PassengerID: "9", DriverPool: true},
		map[string]any{"session_id": "31"},
	)
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(envelope)

	_ = connection.SetReadDeadline(time.Now().Add(time.Second))
	var received event.Envelope
	if err := connection.ReadJSON(&received); err != nil {
		t.Fatalf("ReadJSON() error = %v", err)
	}
	if received.ID != envelope.ID || !received.Scope.DriverPool {
		t.Fatalf("received event = %#v", received)
	}
}

func TestHandlerRejectsUnauthenticatedOrUnsupportedRoles(t *testing.T) {
	hub := NewHub()

	unauthenticated := newTestHandler(hub, authenticatorStub{err: errors.New("invalid")})
	request := httptest.NewRequest(http.MethodGet, "/api/v1/realtime/ws", nil)
	request.Header.Set("Authorization", "Bearer invalid")
	response := httptest.NewRecorder()
	unauthenticated.ServeHTTP(response, request)
	if response.Code != http.StatusUnauthorized {
		t.Fatalf("unauthenticated status = %d, want %d", response.Code, http.StatusUnauthorized)
	}

	unsupportedRole := newTestHandler(hub, authenticatorStub{identity: security.Identity{Subject: "7", Role: "admin"}})
	request = httptest.NewRequest(http.MethodGet, "/api/v1/realtime/ws", nil)
	request.Header.Set("Authorization", "Bearer valid")
	response = httptest.NewRecorder()
	unsupportedRole.ServeHTTP(response, request)
	if response.Code != http.StatusForbidden {
		t.Fatalf("unsupported role status = %d, want %d", response.Code, http.StatusForbidden)
	}
}

func TestHandlerClosesConnectionForOversizedClientMessage(t *testing.T) {
	hub := NewHub()
	handler := newTestHandler(hub, authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}})
	server := newIPv4TestServer(t, handler)
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.URL, "http")
	connection, _, err := websocket.DefaultDialer.Dial(url, http.Header{"Authorization": []string{"Bearer valid"}})
	if err != nil {
		t.Fatalf("Dial() error = %v", err)
	}
	defer connection.Close()

	oversizedMessage := strings.Repeat("x", _maximumMessageSize+1)
	if err := connection.WriteMessage(websocket.TextMessage, []byte(oversizedMessage)); err != nil {
		t.Fatalf("WriteMessage() error = %v", err)
	}
	if err := connection.SetReadDeadline(time.Now().Add(time.Second)); err != nil {
		t.Fatalf("SetReadDeadline() error = %v", err)
	}
	if _, _, err := connection.ReadMessage(); err == nil {
		t.Fatal("ReadMessage() succeeded after an oversized client frame")
	}
}

func TestHandlerScavengesSubscriptionAfterAbruptSocketDisconnect(t *testing.T) {
	hub := NewHub()
	handler := newTestHandler(
		hub,
		authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}},
	)
	server := newIPv4TestServer(t, handler)
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.URL, "http")
	connection, _, err := websocket.DefaultDialer.Dial(
		url,
		http.Header{"Authorization": []string{"Bearer valid"}},
	)
	if err != nil {
		t.Fatalf("Dial() error = %v", err)
	}

	if got := hub.topicSubscriberCount("driver:7"); got != 1 {
		t.Fatalf("subscriber count after dial = %d, want 1", got)
	}
	if err := connection.UnderlyingConn().Close(); err != nil {
		t.Fatalf("close underlying connection: %v", err)
	}

	deadline := time.Now().Add(time.Second)
	for time.Now().Before(deadline) {
		if hub.topicSubscriberCount("driver:7") == 0 {
			return
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatalf("subscription remained after abrupt disconnect")
}

func TestHandlerClosesAtCredentialExpiryDespitePongs(t *testing.T) {
	hub := NewHub()
	defer hub.Close()
	expires := time.Now().Add(150 * time.Millisecond)
	handler := newTestHandler(hub, authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver", ExpiresAt: expires}})
	server := newIPv4TestServer(t, handler)
	defer server.Close()
	connection, _, err := websocket.DefaultDialer.Dial("ws"+strings.TrimPrefix(server.URL, "http"), http.Header{"Authorization": []string{"Bearer valid"}})
	if err != nil {
		t.Fatal(err)
	}
	defer connection.Close()
	done := make(chan struct{})
	defer close(done)
	go func() {
		ticker := time.NewTicker(10 * time.Millisecond)
		defer ticker.Stop()
		for {
			select {
			case <-done:
				return
			case <-ticker.C:
				if connection.WriteControl(websocket.PongMessage, nil, time.Now().Add(100*time.Millisecond)) != nil {
					return
				}
			}
		}
	}()
	if err := connection.SetReadDeadline(expires.Add(time.Second)); err != nil {
		t.Fatal(err)
	}
	_, _, err = connection.ReadMessage()
	if err == nil {
		t.Fatal("expired connection remained readable")
	}
	if timeout, ok := errors.AsType[net.Error](err); ok && timeout.Timeout() {
		t.Fatalf("server kept expired credentials alive despite pongs: %v", err)
	}
	if time.Now().Before(expires) {
		t.Fatalf("connection closed before credential expiry: %v", err)
	}
}

func TestHandlerRejectsExcessiveConnectionsPerUser(t *testing.T) {
	hub := NewHub(WithConnectionLimits(10, 1))
	defer hub.Close()
	handler := newTestHandler(hub, authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}})
	server := newIPv4TestServer(t, handler)
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.URL, "http")
	conn, _, err := websocket.DefaultDialer.Dial(url, http.Header{"Authorization": []string{"Bearer valid"}})
	if err != nil {
		t.Fatalf("first Dial() error = %v", err)
	}
	defer conn.Close()

	_, resp, err := websocket.DefaultDialer.Dial(url, http.Header{"Authorization": []string{"Bearer valid"}})
	if err == nil {
		t.Fatal("second Dial() exceeded per-user limit")
	}
	if resp == nil || resp.StatusCode != http.StatusTooManyRequests {
		t.Fatalf("second Dial() response = %v, want 429", resp)
	}
}

func TestHandlerClosesRealtimeSocketOnUnexpectedClientFrame(t *testing.T) {
	hub := NewHub()
	defer hub.Close()
	handler := newTestHandler(hub, authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}})
	server := newIPv4TestServer(t, handler)
	defer server.Close()

	url := "ws" + strings.TrimPrefix(server.URL, "http")
	conn, _, err := websocket.DefaultDialer.Dial(url, http.Header{"Authorization": []string{"Bearer valid"}})
	if err != nil {
		t.Fatalf("Dial() error = %v", err)
	}
	defer conn.Close()

	if err := conn.WriteMessage(websocket.TextMessage, []byte(`{"unexpected":true}`)); err != nil {
		t.Fatalf("WriteMessage() error = %v", err)
	}
	_ = conn.SetReadDeadline(time.Now().Add(time.Second))
	if _, _, err := conn.ReadMessage(); err == nil {
		t.Fatal("expected server-push realtime socket to close after unexpected client data frame")
	}
}
