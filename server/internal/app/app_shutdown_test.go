//go:build unix

package app

import (
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"syscall"
	"testing"
	"time"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/ws"
	"github.com/gorilla/websocket"
)

func TestRunDeliversInFlightEventOnSIGTERM(t *testing.T) {
	const addressKey = "DRIVEAPP_SHUTDOWN_TEST_ADDRESS"
	if address := os.Getenv(addressKey); address != "" {
		runShutdownTestServer(t, address)
		return
	}

	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	address := listener.Addr().String()
	if err := listener.Close(); err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 25*time.Second)
	defer cancel()
	process := exec.CommandContext(ctx, os.Args[0], "-test.run=^TestRunDeliversInFlightEventOnSIGTERM$")
	process.Env = append(os.Environ(), addressKey+"="+address)
	process.Stdout = os.Stderr
	process.Stderr = os.Stderr
	if err := process.Start(); err != nil {
		t.Fatal(err)
	}
	processDone := make(chan error, 1)
	go func() {
		processDone <- process.Wait()
		close(processDone)
	}()
	t.Cleanup(func() {
		cancel()
		<-processDone
	})

	dialer := websocket.Dialer{HandshakeTimeout: time.Second}
	var live *websocket.Conn
	for {
		live, _, err = dialer.DialContext(ctx, "ws://"+address+"/updates", http.Header{"Authorization": {"Bearer test"}})
		if err == nil {
			break
		}
		if !errors.Is(err, syscall.ECONNREFUSED) {
			t.Fatal(err)
		}
		select {
		case err := <-processDone:
			t.Fatalf("server exited before accepting connections: %v", err)
		case <-ctx.Done():
			t.Fatal(ctx.Err())
		case <-time.After(10 * time.Millisecond):
		}
	}
	defer live.Close()
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, "http://"+address+"/ride", nil)
	if err != nil {
		t.Fatal(err)
	}
	response, err := http.DefaultClient.Do(request)
	if err != nil {
		t.Fatal(err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		t.Fatalf("mutation response = %d, want 200", response.StatusCode)
	}
	shutdownDeadline := time.Now().Add(18 * time.Second)
	if err := live.SetReadDeadline(shutdownDeadline); err != nil {
		t.Fatal(err)
	}
	if err := process.Process.Signal(syscall.SIGTERM); err != nil {
		t.Fatal(err)
	}
	var received event.Envelope
	if err := live.ReadJSON(&received); err != nil || received.ID != "final-ride-event" {
		t.Fatalf("live event = %q, error = %v", received.ID, err)
	}
	if _, _, err := live.ReadMessage(); !websocket.IsCloseError(err, websocket.CloseGoingAway) {
		t.Fatalf("socket close = %v, want going away", err)
	}
	if body, err := io.ReadAll(response.Body); err != nil || string(body) != "committed" {
		t.Fatalf("mutation response body = %q, error = %v", body, err)
	}
	select {
	case err := <-processDone:
		if err != nil || time.Now().After(shutdownDeadline) {
			t.Fatalf("server did not exit cleanly within 18 seconds: %v", err)
		}
	case <-time.After(time.Until(shutdownDeadline)):
		t.Fatal("server did not exit within 18 seconds")
	}
}

func runShutdownTestServer(t *testing.T, address string) {
	t.Helper()
	ctx, stop := signal.NotifyContext(t.Context(), syscall.SIGTERM)
	defer stop()
	hub := ws.NewHub(ws.WithAsyncDelivery(_realtimeDeliveryQueueSize))
	subscriber := newTestSubscriber(nil)
	subscriber.signalReady()
	update, err := event.New("final-ride-event", event.RideMatched, time.Now(), event.Scope{PassengerID: "1"}, nil)
	if err != nil {
		t.Fatal(err)
	}
	draining := make(chan struct{})
	mux := http.NewServeMux()
	mux.Handle("/updates", ws.NewHandler(ws.HandlerDependencies{Hub: hub, Authenticator: shutdownTestAuthenticator{}}))
	mux.HandleFunc("POST /ride", func(writer http.ResponseWriter, request *http.Request) {
		writer.WriteHeader(http.StatusOK)
		if err := http.NewResponseController(writer).Flush(); err != nil {
			return
		}
		select {
		case <-request.Context().Done():
			return
		case <-draining:
			hub.Publish(update)
			_, _ = io.WriteString(writer, "committed")
		}
	})
	server := &http.Server{Addr: address, Handler: mux}
	server.RegisterOnShutdown(func() { close(draining) })
	application := &Application{server: server, eventHub: hub, eventSubscriber: subscriber}
	if err := application.Run(ctx); err != nil {
		t.Fatal(err)
	}
}

type shutdownTestAuthenticator struct{}

func (shutdownTestAuthenticator) VerifyIdentity(string) (security.Identity, error) {
	return security.Identity{Subject: "1", Role: "passenger", ExpiresAt: time.Now().Add(time.Minute)}, nil
}
