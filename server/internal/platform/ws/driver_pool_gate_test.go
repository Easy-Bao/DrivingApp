package ws

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/gorilla/websocket"
)

type driverAccessStub struct {
	mutex  sync.Mutex
	access DriverAccess
	err    error
	calls  int
}

func (stub *driverAccessStub) DriverAccess(context.Context, string) (DriverAccess, error) {
	stub.mutex.Lock()
	defer stub.mutex.Unlock()
	stub.calls++
	return stub.access, stub.err
}

func (stub *driverAccessStub) set(access DriverAccess) {
	stub.mutex.Lock()
	defer stub.mutex.Unlock()
	stub.access = access
}

func newGatedDriverHandler(hub *Hub, access DriverAccessChecker) *Handler {
	return NewHandler(HandlerDependencies{
		Hub:           hub,
		Authenticator: authenticatorStub{identity: security.Identity{Subject: "7", Role: "driver"}},
		DriverAccess:  access,
	})
}

func publishTestEvent(t *testing.T, hub *Hub, id string, scope event.Scope) {
	t.Helper()
	envelope, err := event.New(id, event.RideOfferCreated, time.Now().UTC(), scope, map[string]any{"session_id": "31"})
	if err != nil {
		t.Fatalf("New() error = %v", err)
	}
	hub.Publish(envelope)
}

func dialGatedDriver(t *testing.T, handler http.Handler) *websocket.Conn {
	t.Helper()
	server := newIPv4TestServer(t, handler)
	t.Cleanup(func() { _ = server.Close() })
	url := "ws" + strings.TrimPrefix(server.URL, "http")
	connection, _, err := websocket.DefaultDialer.Dial(url, http.Header{"Authorization": []string{"Bearer valid"}})
	if err != nil {
		t.Fatalf("Dial() error = %v", err)
	}
	t.Cleanup(func() { _ = connection.Close() })
	return connection
}

func TestHandlerRefusesDriversWithoutRealtimeAccess(t *testing.T) {
	cases := []struct {
		name   string
		access *driverAccessStub
		want   int
	}{
		{name: "suspended or unverified", access: &driverAccessStub{}, want: http.StatusForbidden},
		{name: "lookup failure", access: &driverAccessStub{err: errors.New("database down")}, want: http.StatusServiceUnavailable},
	}
	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			handler := newGatedDriverHandler(NewHub(), testCase.access)
			request := httptest.NewRequest(http.MethodGet, "/api/v1/realtime/ws", nil)
			request.Header.Set("Authorization", "Bearer valid")
			response := httptest.NewRecorder()
			handler.ServeHTTP(response, request)
			if response.Code != testCase.want {
				t.Fatalf("status = %d, want %d", response.Code, testCase.want)
			}
		})
	}
}

func TestHandlerWithholdsPoolOffersFromOfflineDrivers(t *testing.T) {
	hub := NewHub()
	access := &driverAccessStub{access: DriverAccess{Allowed: true}}
	connection := dialGatedDriver(t, newGatedDriverHandler(hub, access))

	publishTestEvent(t, hub, "event-pool", event.Scope{PassengerID: "9", DriverPool: true})
	publishTestEvent(t, hub, "event-direct", event.Scope{DriverID: "7"})

	_ = connection.SetReadDeadline(time.Now().Add(time.Second))
	var received event.Envelope
	if err := connection.ReadJSON(&received); err != nil {
		t.Fatalf("ReadJSON() error = %v", err)
	}
	if received.ID != "event-direct" {
		t.Fatalf("received %q, want only the event addressed to the driver", received.ID)
	}
}

func TestDriverPoolGateRechecksStandingAfterThePeriod(t *testing.T) {
	access := &driverAccessStub{access: DriverAccess{Allowed: true, PoolEligible: true}}
	now := time.Now()
	gate := &driverPoolGate{
		checker:   access,
		driverID:  "7",
		logger:    NewHandler(HandlerDependencies{}).logger,
		period:    5 * time.Second,
		eligible:  true,
		checkedAt: now,
		now:       func() time.Time { return now },
	}
	pool := event.Envelope{Scope: event.Scope{DriverPool: true}}
	if !gate.gates(pool) || gate.gates(event.Envelope{Scope: event.Scope{DriverPool: true, DriverID: "7"}}) {
		t.Fatal("only events reaching the driver through the shared pool are gated")
	}

	access.set(DriverAccess{Allowed: true, PoolEligible: false})
	if deliver, keepOpen := gate.allow(context.Background()); !deliver || !keepOpen || access.calls != 0 {
		t.Fatalf("within the period: deliver=%v keepOpen=%v calls=%d", deliver, keepOpen, access.calls)
	}

	now = now.Add(6 * time.Second)
	if deliver, keepOpen := gate.allow(context.Background()); deliver || !keepOpen {
		t.Fatalf("after going offline: deliver=%v keepOpen=%v", deliver, keepOpen)
	}

	now = now.Add(6 * time.Second)
	access.set(DriverAccess{})
	if _, keepOpen := gate.allow(context.Background()); keepOpen {
		t.Fatal("a suspended driver connection must close")
	}
}
