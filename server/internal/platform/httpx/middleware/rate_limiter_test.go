package middleware

import (
	"context"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

type failingCounterStore struct{}

func (failingCounterStore) Increment(context.Context, string, time.Duration) (int64, error) {
	return 0, errors.New("counter store unavailable")
}

func newTestRateLimiter(store CounterStore, config RateLimitConfig) *RateLimiter {
	return NewRateLimiter(RateLimiterDependencies{Store: store, Config: config})
}

func TestRoutePoliciesUseNonZeroValues(t *testing.T) {
	for _, policy := range []RoutePolicy{
		RouteDefault,
		RouteHealth,
		RouteAuthentication,
		RouteRefresh,
		RouteRealtimeConnection,
		RouteTelemetry,
		RouteLocationQuery,
		RouteFareQuery,
		RouteDocumentUpload,
		RouteOnlinePresence,
		RouteCommand,
		RouteRead,
	} {
		if policy == 0 {
			t.Fatal("route policy used the zero value")
		}
	}
}

func TestRateLimiterRejectsReadRequestsAfterTheirLimit(t *testing.T) {
	config := DefaultRateLimitConfig()
	config.Read = 2
	limiter := newTestRateLimiter(NewMemoryCounterStore(), config)
	handler := limiter.MiddlewareFor(RouteRead)(noContentHandler())

	for index := range 2 {
		response := serveRateLimitedRequest(handler, http.MethodGet, "/api/v1/rides/1", "192.0.2.10:1234")
		if response.Code != http.StatusNoContent {
			t.Fatalf("request %d status = %d, want %d", index+1, response.Code, http.StatusNoContent)
		}
	}

	response := serveRateLimitedRequest(handler, http.MethodGet, "/api/v1/rides/1", "192.0.2.10:1234")
	if response.Code != http.StatusTooManyRequests {
		t.Fatalf("status = %d, want %d", response.Code, http.StatusTooManyRequests)
	}
	if response.Header().Get("Retry-After") == "" {
		t.Error("rate-limited response did not include Retry-After")
	}
}

func TestRateLimiterUsesSeparateAuthenticationLimit(t *testing.T) {
	config := DefaultRateLimitConfig()
	config.Authentication = 1
	config.Refresh = 1
	config.Mutation = 10
	limiter := newTestRateLimiter(NewMemoryCounterStore(), config)
	authenticationHandler := limiter.MiddlewareFor(RouteAuthentication)(noContentHandler())
	refreshHandler := limiter.MiddlewareFor(RouteRefresh)(noContentHandler())
	mutationHandler := limiter.MiddlewareFor(RouteCommand)(noContentHandler())

	first := serveRateLimitedRequest(authenticationHandler, http.MethodPost, "/api/v1/auth/login", "192.0.2.11:1234")
	if first.Code != http.StatusNoContent {
		t.Fatalf("first auth status = %d, want %d", first.Code, http.StatusNoContent)
	}
	second := serveRateLimitedRequest(authenticationHandler, http.MethodPost, "/api/v1/auth/login", "192.0.2.11:1234")
	if second.Code != http.StatusTooManyRequests {
		t.Fatalf("second auth status = %d, want %d", second.Code, http.StatusTooManyRequests)
	}

	refresh := serveRateLimitedRequest(refreshHandler, http.MethodPost, "/api/v1/auth/refresh", "192.0.2.11:1234")
	if refresh.Code != http.StatusNoContent {
		t.Fatalf("first refresh status = %d, want %d", refresh.Code, http.StatusNoContent)
	}
	secondRefresh := serveRateLimitedRequest(refreshHandler, http.MethodPost, "/api/v1/auth/refresh", "192.0.2.11:1234")
	if secondRefresh.Code != http.StatusTooManyRequests {
		t.Fatalf("second refresh status = %d, want %d", secondRefresh.Code, http.StatusTooManyRequests)
	}

	mutation := serveRateLimitedRequest(mutationHandler, http.MethodPost, "/api/v1/rides", "192.0.2.11:1234")
	if mutation.Code != http.StatusNoContent {
		t.Fatalf("mutation status = %d, want independent bucket", mutation.Code)
	}
}

func TestRateLimiterProtectsFareCalculationRequests(t *testing.T) {
	config := DefaultRateLimitConfig()
	config.Fare = 1
	handler := newTestRateLimiter(NewMemoryCounterStore(), config).MiddlewareFor(RouteFareQuery)(noContentHandler())

	first := serveRateLimitedRequest(handler, http.MethodPost, "/api/v1/bids/fare", "192.0.2.12:1234")
	if first.Code != http.StatusNoContent {
		t.Fatalf("first fare status = %d, want %d", first.Code, http.StatusNoContent)
	}
	if first.Header().Get("X-RateLimit-Limit") != "1" {
		t.Fatalf("fare request limit header = %q, want 1", first.Header().Get("X-RateLimit-Limit"))
	}

	second := serveRateLimitedRequest(handler, http.MethodPost, "/api/v1/bids/fare", "192.0.2.12:1234")
	if second.Code != http.StatusTooManyRequests {
		t.Fatalf("second fare status = %d, want %d", second.Code, http.StatusTooManyRequests)
	}
}

func TestRateLimiterKeepsTelemetrySeparateFromMutations(t *testing.T) {
	config := DefaultRateLimitConfig()
	config.Telemetry = 1
	config.Mutation = 1
	limiter := newTestRateLimiter(NewMemoryCounterStore(), config)
	telemetryHandler := limiter.MiddlewareFor(RouteTelemetry)(noContentHandler())
	mutationHandler := limiter.MiddlewareFor(RouteCommand)(noContentHandler())
	remoteAddr := "192.0.2.13:1234"

	telemetryResponse := serveRateLimitedRequest(
		telemetryHandler,
		http.MethodPost,
		"/api/v1/telemetry/location",
		remoteAddr,
	)
	if telemetryResponse.Code != http.StatusNoContent {
		t.Fatalf("telemetry status = %d", telemetryResponse.Code)
	}
	mutationResponse := serveRateLimitedRequest(
		mutationHandler,
		http.MethodPost,
		"/api/v1/rides",
		remoteAddr,
	)
	if mutationResponse.Code != http.StatusNoContent {
		t.Fatalf("mutation status = %d", mutationResponse.Code)
	}
	secondTelemetryResponse := serveRateLimitedRequest(
		telemetryHandler,
		http.MethodPost,
		"/api/v1/telemetry/location",
		remoteAddr,
	)
	if secondTelemetryResponse.Code != http.StatusTooManyRequests {
		t.Fatalf("second telemetry status = %d, want %d", secondTelemetryResponse.Code, http.StatusTooManyRequests)
	}
}

func TestRateLimiterClassifiesEveryWorkload(t *testing.T) {
	config := RateLimitConfig{
		Authentication: 11,
		Refresh:        12,
		Location:       22,
		Fare:           33,
		Connection:     44,
		Telemetry:      55,
		Mutation:       66,
		Upload:         88,
		Read:           77,
		Window:         time.Minute,
	}
	limiter := newTestRateLimiter(NewMemoryCounterStore(), config)
	for _, test := range []struct {
		name   string
		policy RoutePolicy
		method string
		limit  string
	}{
		{name: "authentication", policy: RouteAuthentication, method: http.MethodPost, limit: "11"},
		{name: "refresh", policy: RouteRefresh, method: http.MethodPost, limit: "12"},
		{name: "location", policy: RouteLocationQuery, method: http.MethodGet, limit: "22"},
		{name: "fare", policy: RouteFareQuery, method: http.MethodPost, limit: "33"},
		{name: "document upload", policy: RouteDocumentUpload, method: http.MethodPost, limit: "88"},
		{name: "online presence", policy: RouteOnlinePresence, method: http.MethodPost, limit: "66"},
		{name: "connection", policy: RouteRealtimeConnection, method: http.MethodGet, limit: "44"},
		{name: "telemetry", policy: RouteTelemetry, method: http.MethodPost, limit: "55"},
		{name: "mutation", policy: RouteCommand, method: http.MethodPost, limit: "66"},
		{name: "read", policy: RouteRead, method: http.MethodGet, limit: "77"},
	} {
		t.Run(test.name, func(t *testing.T) {
			handler := limiter.MiddlewareFor(test.policy)(noContentHandler())
			response := serveRateLimitedRequest(handler, test.method, "/route", "192.0.2.18:1234")
			if value := response.Header().Get("X-RateLimit-Limit"); value != test.limit {
				t.Fatalf("limit = %q, want %q", value, test.limit)
			}
		})
	}
}

func TestRateLimiterDoesNotTrustRawForwardedAddress(t *testing.T) {
	config := DefaultRateLimitConfig()
	config.Read = 1
	handler := newTestRateLimiter(NewMemoryCounterStore(), config).MiddlewareFor(RouteRead)(noContentHandler())

	firstRequest := httptest.NewRequest(http.MethodGet, "/api/v1/rides/1", nil)
	firstRequest.RemoteAddr = "192.0.2.14:1234"
	firstRequest.Header.Set("X-Forwarded-For", "203.0.113.1")
	firstResponse := httptest.NewRecorder()
	handler.ServeHTTP(firstResponse, firstRequest)

	secondRequest := httptest.NewRequest(http.MethodGet, "/api/v1/rides/1", nil)
	secondRequest.RemoteAddr = "192.0.2.14:1234"
	secondRequest.Header.Set("X-Forwarded-For", "203.0.113.2")
	secondResponse := httptest.NewRecorder()
	handler.ServeHTTP(secondResponse, secondRequest)
	if secondResponse.Code != http.StatusTooManyRequests {
		t.Fatalf("status = %d, want spoofed address to share connection bucket", secondResponse.Code)
	}
}

func TestRateLimiterFailsClosedForPublicProtection(t *testing.T) {
	called := false
	handler := newTestRateLimiter(failingCounterStore{}, DefaultRateLimitConfig()).MiddlewareFor(RouteAuthentication)(
		http.HandlerFunc(func(http.ResponseWriter, *http.Request) {
			called = true
		}),
	)
	response := serveRateLimitedRequest(handler, http.MethodPost, "/api/v1/auth/login", "192.0.2.15:1234")
	if response.Code != http.StatusServiceUnavailable || called {
		t.Fatalf("status = %d, handler called = %t", response.Code, called)
	}
	if response.Header().Get("Retry-After") != "1" {
		t.Fatalf("Retry-After = %q, want 1", response.Header().Get("Retry-After"))
	}
}

func TestRateLimiterFailsOpenForAuthenticatedTraffic(t *testing.T) {
	for _, test := range []struct {
		name   string
		policy RoutePolicy
		method string
	}{
		{name: "telemetry", policy: RouteTelemetry, method: http.MethodPost},
		{name: "command", policy: RouteCommand, method: http.MethodPost},
		{name: "read", policy: RouteRead, method: http.MethodGet},
	} {
		t.Run(test.name, func(t *testing.T) {
			handler := newTestRateLimiter(failingCounterStore{}, DefaultRateLimitConfig()).MiddlewareFor(test.policy)(noContentHandler())
			response := serveRateLimitedRequest(handler, test.method, "/route", "192.0.2.16:1234")
			if response.Code != http.StatusNoContent {
				t.Fatalf("status = %d, want request to continue", response.Code)
			}
		})
	}
}

func TestRateLimiterBypassesHealthAndPreflight(t *testing.T) {
	limiter := newTestRateLimiter(failingCounterStore{}, DefaultRateLimitConfig())
	for _, request := range []struct {
		method string
		path   string
	}{
		{method: http.MethodGet, path: "/health"},
		{method: http.MethodOptions, path: "/api/v1/auth/login"},
	} {
		policy := RouteDefault
		if request.path == "/health" {
			policy = RouteHealth
		}
		handler := limiter.MiddlewareFor(policy)(noContentHandler())
		response := serveRateLimitedRequest(handler, request.method, request.path, "192.0.2.17:1234")
		if response.Code != http.StatusNoContent {
			t.Fatalf("%s %s status = %d", request.method, request.path, response.Code)
		}
	}
}

func TestMemoryCounterStorePrunesExpiredEntries(t *testing.T) {
	store := NewMemoryCounterStore()
	for index := range _memoryCounterCleanupInterval * 2 {
		if _, err := store.Increment(context.Background(), fmt.Sprintf("client-%d", index), time.Nanosecond); err != nil {
			t.Fatalf("increment %d: %v", index, err)
		}
	}

	if len(store.entries) >= _memoryCounterCleanupInterval*2 {
		t.Fatalf("expired counter entries were retained: %d", len(store.entries))
	}
}

func TestMemoryCounterStoreHonorsCancelledContext(t *testing.T) {
	store := NewMemoryCounterStore()
	ctx, cancel := context.WithCancel(context.Background())
	cancel()

	if _, err := store.Increment(ctx, "cancelled", time.Minute); !errors.Is(err, context.Canceled) {
		t.Fatalf("increment error = %v, want context canceled", err)
	}
}

func TestRetryAfterSecondsReportsCurrentWindowRemainder(t *testing.T) {
	got := retryAfterSeconds(time.Unix(125, 0), time.Minute)
	if got != 55 {
		t.Fatalf("retry-after seconds = %d, want 55", got)
	}
}

func TestRateLimiterBucketsIPv6By64Prefix(t *testing.T) {
	config := DefaultRateLimitConfig()
	config.Authentication = 1
	handler := newTestRateLimiter(NewMemoryCounterStore(), config).MiddlewareFor(RouteAuthentication)(noContentHandler())

	first := serveRateLimitedRequest(handler, http.MethodPost, "/api/v1/auth/login", "[2001:db8:abcd:1::1]:1234")
	if first.Code != http.StatusNoContent {
		t.Fatalf("first IPv6 status = %d, want 204", first.Code)
	}
	second := serveRateLimitedRequest(handler, http.MethodPost, "/api/v1/auth/login", "[2001:db8:abcd:1::dead:beef]:5678")
	if second.Code != http.StatusTooManyRequests {
		t.Fatalf("same /64 IPv6 status = %d, want 429", second.Code)
	}
	otherSubnet := serveRateLimitedRequest(handler, http.MethodPost, "/api/v1/auth/login", "[2001:db8:abcd:2::1]:1234")
	if otherSubnet.Code != http.StatusNoContent {
		t.Fatalf("different /64 IPv6 status = %d, want 204", otherSubnet.Code)
	}
}

func noContentHandler() http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		writer.WriteHeader(http.StatusNoContent)
	})
}

func serveRateLimitedRequest(handler http.Handler, method, path, remoteAddr string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(method, path, nil)
	request.RemoteAddr = remoteAddr
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	return response
}
