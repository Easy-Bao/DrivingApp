package fcm

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
)

func TestSendPostsAndroidNotification(t *testing.T) {
	var path string
	var received sendRequest
	server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		path = request.URL.Path
		if err := json.NewDecoder(request.Body).Decode(&received); err != nil {
			t.Errorf("decode request: %v", err)
		}
		writer.WriteHeader(http.StatusOK)
		_, _ = writer.Write([]byte(`{"name":"projects/demo/messages/1"}`))
	}))
	defer server.Close()

	sender, err := NewSender(server.Client(), "demo", WithEndpoint(server.URL))
	if err != nil {
		t.Fatalf("NewSender() error = %v", err)
	}
	err = sender.Send(context.Background(), "device-token", domain.Message{
		Title:   "New ride request",
		Body:    "Plaza to Airport",
		Channel: domain.ChannelRides,
		Tag:     "offer-4",
		TTL:     30 * time.Second,
		Data:    map[string]string{"type": "ride_request"},
	})
	if err != nil {
		t.Fatalf("Send() error = %v", err)
	}
	if path != "/v1/projects/demo/messages:send" {
		t.Fatalf("path = %q", path)
	}
	got := received.Message
	if got.Token != "device-token" || got.Notification.Title != "New ride request" ||
		got.Android.Priority != "HIGH" || got.Android.TTL != "30s" ||
		got.Android.Notification.ChannelID != "rides" || got.Android.Notification.Tag != "offer-4" ||
		got.Data["type"] != "ride_request" {
		t.Fatalf("message = %+v", got)
	}
}

func TestSendReportsUnregisteredTokens(t *testing.T) {
	cases := map[string]struct {
		status int
		body   string
	}{
		"unregistered detail": {status: http.StatusNotFound, body: `{"error":{"status":"NOT_FOUND","details":[{"errorCode":"UNREGISTERED"}]}}`},
		"sender mismatch":     {status: http.StatusForbidden, body: `{"error":{"status":"PERMISSION_DENIED","details":[{"errorCode":"SENDER_ID_MISMATCH"}]}}`},
		"bare not found":      {status: http.StatusNotFound, body: ``},
	}
	for name, input := range cases {
		t.Run(name, func(t *testing.T) {
			server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
				writer.WriteHeader(input.status)
				_, _ = writer.Write([]byte(input.body))
			}))
			defer server.Close()
			sender, _ := NewSender(server.Client(), "demo", WithEndpoint(server.URL))
			if err := sender.Send(context.Background(), "token", domain.Message{}); !errors.Is(err, domain.ErrTokenUnregistered) {
				t.Fatalf("Send() error = %v", err)
			}
		})
	}
}

func TestSendKeepsTokenOnServerErrors(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		writer.WriteHeader(http.StatusServiceUnavailable)
		_, _ = writer.Write([]byte(`{"error":{"status":"UNAVAILABLE"}}`))
	}))
	defer server.Close()
	sender, _ := NewSender(server.Client(), "demo", WithEndpoint(server.URL))
	err := sender.Send(context.Background(), "token", domain.Message{})
	if !errors.Is(err, domain.ErrTemporarilyUnavailable) || errors.Is(err, domain.ErrTokenUnregistered) {
		t.Fatalf("Send() error = %v", err)
	}
}

func TestNewSenderFromServiceAccountRejectsInvalidJSON(t *testing.T) {
	if _, err := NewSenderFromServiceAccount(context.Background(), []byte(`{"type":"authorized_user"}`)); err == nil {
		t.Fatal("NewSenderFromServiceAccount() error = nil")
	}
}
