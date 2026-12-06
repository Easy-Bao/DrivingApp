package app

import (
	"bytes"
	"encoding/json"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/go-chi/chi/v5"
)

func TestWriteReadinessResponse(t *testing.T) {
	tests := []struct {
		name   string
		status int
		state  readinessState
		want   string
	}{
		{name: "ready", status: http.StatusOK, state: _readinessReady, want: "ready"},
		{name: "not ready", status: http.StatusServiceUnavailable, want: "not_ready"},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			writer := httptest.NewRecorder()
			writeReadinessResponse(writer, test.status, test.state)

			if writer.Code != test.status {
				t.Fatalf("status = %d, want %d", writer.Code, test.status)
			}
			var body map[string]string
			if err := json.Unmarshal(writer.Body.Bytes(), &body); err != nil {
				t.Fatalf("decode readiness response: %v", err)
			}
			if body["status"] != test.want {
				t.Fatalf("status body = %q, want %q", body["status"], test.want)
			}
			if body["service"] != _serviceName {
				t.Fatalf("service body = %q, want %q", body["service"], _serviceName)
			}
		})
	}
}

func TestLivenessStaysUpWhileReadinessNamesMissingDependencies(t *testing.T) {
	var logs bytes.Buffer
	router := chi.NewRouter()
	registerHealthRoutesWithSubscriber(
		router,
		nil,
		nil,
		disconnectedSubscriber{},
		slog.New(slog.NewJSONHandler(&logs, nil)),
	)

	for _, path := range []string{"/health", "/healthz"} {
		response := httptest.NewRecorder()
		router.ServeHTTP(response, httptest.NewRequest(http.MethodGet, path, nil))
		if response.Code != http.StatusOK {
			t.Fatalf("%s status = %d, want %d", path, response.Code, http.StatusOK)
		}
	}
	if logs.Len() != 0 {
		t.Fatalf("liveness logged dependency checks: %s", logs.String())
	}

	response := httptest.NewRecorder()
	router.ServeHTTP(response, httptest.NewRequest(http.MethodGet, "/readyz", nil))
	if response.Code != http.StatusServiceUnavailable {
		t.Fatalf("readyz status = %d, want %d", response.Code, http.StatusServiceUnavailable)
	}
	for _, dependency := range []string{"postgres", "redis", "realtime_subscriber"} {
		if !strings.Contains(logs.String(), dependency) {
			t.Fatalf("readiness log %s does not name %s", logs.String(), dependency)
		}
	}
	if strings.Contains(response.Body.String(), "redis") {
		t.Fatalf("readiness response exposed dependency names: %s", response.Body.String())
	}
}

type disconnectedSubscriber struct{}

func (disconnectedSubscriber) Connected() bool { return false }
