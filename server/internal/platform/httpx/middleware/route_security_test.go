package middleware

import (
	"context"
	"io"
	"net/http"
	"net/http/httptest"
	"slices"
	"strconv"
	"strings"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

func TestRouteSecurityLimitsBodiesBeforeAuthentication(t *testing.T) {
	security := NewRouteSecurity(RouteSecurityDependencies{
		Config: SecurityConfig{JSONBodyLimit: 16, UploadBodyLimit: 32},
	})
	authentication := func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.WriteHeader(http.StatusUnauthorized)
		})
	}
	handler := security.Middleware(RouteCommand)(authentication(http.HandlerFunc(func(
		http.ResponseWriter,
		*http.Request,
	) {
	})))
	request := httptest.NewRequest(
		http.MethodPost,
		"/route",
		strings.NewReader(strings.Repeat("x", 17)),
	)
	request.Header.Set("Content-Type", "application/json")
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)

	if response.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("status = %d, want %d", response.Code, http.StatusRequestEntityTooLarge)
	}
}

func TestRouteSecurityUsesUploadLimitForDocumentRoutes(t *testing.T) {
	security := NewRouteSecurity(RouteSecurityDependencies{
		Config: SecurityConfig{JSONBodyLimit: 16, UploadBodyLimit: 32},
	})
	handler := security.Middleware(RouteDocumentUpload)(http.HandlerFunc(func(
		writer http.ResponseWriter,
		request *http.Request,
	) {
		if _, err := request.Body.Read(make([]byte, 33)); err != nil {
			t.Errorf("read document body: %v", err)
		}
		writer.WriteHeader(http.StatusNoContent)
	}))
	request := httptest.NewRequest(http.MethodPost, "/route", strings.NewReader(strings.Repeat("x", 32)))
	request.Header.Set("Content-Type", "application/octet-stream")
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)

	if response.Code != http.StatusNoContent {
		t.Fatalf("status = %d, want %d", response.Code, http.StatusNoContent)
	}
}

func TestRouteSecurityAuthenticatedChainScopesIdempotencyToPrincipal(t *testing.T) {
	idempotency := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	)
	security := NewRouteSecurity(RouteSecurityDependencies{Idempotency: idempotency})

	auth := func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			token := request.Header.Get("Authorization")
			if token == "Bearer token-1" || token == "Bearer token-2" {
				ctx := context.WithValue(request.Context(), _principalKey, Principal{UserID: 42, Role: "passenger"})
				next.ServeHTTP(writer, request.WithContext(ctx))
				return
			}
			writer.WriteHeader(http.StatusUnauthorized)
		})
	}

	var handlerCalls int
	endpoint := http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		handlerCalls++
		writer.WriteHeader(http.StatusCreated)
		_, _ = writer.Write([]byte(`{"created":true}`))
	})

	handler := applyMiddlewareChain(security.Authenticated(RouteCommand, auth), endpoint)

	req1 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":100}`))
	req1.Header.Set("Authorization", "Bearer token-1")
	req1.Header.Set("Idempotency-Key", "order-12345678")
	res1 := httptest.NewRecorder()
	handler.ServeHTTP(res1, req1)
	if res1.Code != http.StatusCreated {
		t.Fatalf("first request status = %d, want 201", res1.Code)
	}
	if handlerCalls != 1 {
		t.Fatalf("handler calls = %d, want 1", handlerCalls)
	}

	req2 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":100}`))
	req2.Header.Set("Authorization", "Bearer token-2")
	req2.Header.Set("Idempotency-Key", "order-12345678")
	res2 := httptest.NewRecorder()
	handler.ServeHTTP(res2, req2)
	if res2.Code != http.StatusCreated {
		t.Fatalf("second request status = %d, want 201", res2.Code)
	}
	if handlerCalls != 1 {
		t.Fatalf("handler calls after rotated token = %d, want 1 (replayed from cache)", handlerCalls)
	}
}

func TestRouteSecurityAuthenticatedChainRejectsExpiredTokenBeforeIdempotencyReplay(t *testing.T) {
	idempotency := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	)
	security := NewRouteSecurity(RouteSecurityDependencies{Idempotency: idempotency})

	validToken := true
	auth := func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			if validToken {
				ctx := context.WithValue(request.Context(), _principalKey, Principal{UserID: 42, Role: "passenger"})
				next.ServeHTTP(writer, request.WithContext(ctx))
				return
			}
			writer.WriteHeader(http.StatusUnauthorized)
		})
	}

	endpoint := http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		writer.WriteHeader(http.StatusCreated)
		_, _ = writer.Write([]byte(`{"created":true}`))
	})

	handler := applyMiddlewareChain(security.Authenticated(RouteCommand, auth), endpoint)

	req1 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":100}`))
	req1.Header.Set("Authorization", "Bearer valid-jwt")
	req1.Header.Set("Idempotency-Key", "order-12345678")
	res1 := httptest.NewRecorder()
	handler.ServeHTTP(res1, req1)
	if res1.Code != http.StatusCreated {
		t.Fatalf("first request status = %d, want 201", res1.Code)
	}

	validToken = false
	req2 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":100}`))
	req2.Header.Set("Authorization", "Bearer valid-jwt")
	req2.Header.Set("Idempotency-Key", "order-12345678")
	res2 := httptest.NewRecorder()
	handler.ServeHTTP(res2, req2)
	if res2.Code != http.StatusUnauthorized {
		t.Fatalf("expired token status = %d, want 401 Unauthorized", res2.Code)
	}
}

func applyMiddlewareChain(chain []func(http.Handler) http.Handler, endpoint http.Handler) http.Handler {
	handler := endpoint
	for _, wrap := range slices.Backward(chain) {
		handler = wrap(handler)
	}
	return handler
}

func TestRouteSecurityEnforcesRateLimitAndGuardsBeforeIdempotency(t *testing.T) {
	store := NewMemoryIdempotencyStore()
	idempotency := newTestIdempotency(store, WithIdempotencyExpiration(time.Minute))
	limitConfig := DefaultRateLimitConfig()
	limitConfig.Mutation = 1
	limiter := NewRateLimiter(RateLimiterDependencies{
		Store:  NewMemoryCounterStore(),
		Config: limitConfig,
	})
	security := NewRouteSecurity(RouteSecurityDependencies{
		Config:      SecurityConfig{JSONBodyLimit: 32, UploadBodyLimit: 1024},
		RateLimiter: limiter,
		Idempotency: idempotency,
	})

	handler := security.Middleware(RouteCommand)(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		writer.WriteHeader(http.StatusCreated)
	}))
	for i, want := range []int{http.StatusCreated, http.StatusTooManyRequests} {
		req := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":10}`))
		req.RemoteAddr = "192.0.2.50:1234"
		req.Header.Set("Idempotency-Key", "rate-before-idem-key")
		res := httptest.NewRecorder()
		handler.ServeHTTP(res, req)
		if res.Code != want {
			t.Fatalf("request %d status = %d, want %d", i+1, res.Code, want)
		}
	}

	auth := func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			ctx := context.WithValue(request.Context(), _principalKey, Principal{UserID: 7, Role: "passenger"})
			next.ServeHTTP(writer, request.WithContext(ctx))
		})
	}
	forbidGuard := func(http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.WriteHeader(http.StatusForbidden)
		})
	}
	guardedSecurity := NewRouteSecurity(RouteSecurityDependencies{
		Config:      SecurityConfig{JSONBodyLimit: 32, UploadBodyLimit: 1024},
		Idempotency: newTestIdempotency(failingIdempotencyStore{}),
	})
	guarded := applyMiddlewareChain(
		guardedSecurity.Authenticated(RouteCommand, auth, forbidGuard),
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.WriteHeader(http.StatusOK)
		}),
	)
	req := httptest.NewRequest(http.MethodPost, "/api/v1/drivers/only", strings.NewReader(`{}`))
	req.Header.Set("Idempotency-Key", "guard-before-idem-key")
	res := httptest.NewRecorder()
	guarded.ServeHTTP(res, req)
	if res.Code != http.StatusForbidden {
		t.Fatalf("guarded status = %d, want 403 (idempotency should not run before role guard)", res.Code)
	}

	spoofReq := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(strings.Repeat("a", 64)))
	spoofReq.Header.Set("Content-Type", "multipart/form-data; boundary=evil")
	spoofRes := httptest.NewRecorder()
	guardedSecurity.Middleware(RouteCommand)(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		writer.WriteHeader(http.StatusOK)
	})).ServeHTTP(spoofRes, spoofReq)
	if spoofRes.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("spoofed multipart status = %d, want 413", spoofRes.Code)
	}
}

func TestRouteSecurityGivesAuthorizedUploadsTimeForSlowBodies(t *testing.T) {
	security := NewRouteSecurity(RouteSecurityDependencies{
		Config: SecurityConfig{JSONBodyLimit: 1 << 10, UploadBodyLimit: 1 << 10},
	})
	authenticate := func(next http.Handler) http.Handler { return next }
	readBody := http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		body, err := io.ReadAll(request.Body)
		if err != nil {
			writer.WriteHeader(http.StatusRequestTimeout)
			return
		}
		_, _ = writer.Write(body)
	})
	mux := http.NewServeMux()
	route := func(policy RoutePolicy) http.Handler {
		handler := http.Handler(readBody)
		chain := security.Authenticated(policy, authenticate)
		for _, middleware := range slices.Backward(chain) {
			handler = middleware(handler)
		}
		return handler
	}
	mux.Handle("/upload", route(RouteDocumentUpload))
	mux.Handle("/json", route(RouteRead))
	server := httptest.NewUnstartedServer(mux)
	server.Config.ReadTimeout = 150 * time.Millisecond
	server.Start()
	defer server.Close()

	slowPost := func(path string) (int, string, error) {
		reader, writer := io.Pipe()
		go func() {
			for range 4 {
				time.Sleep(100 * time.Millisecond)
				if _, err := writer.Write([]byte("chunk")); err != nil {
					return
				}
			}
			_ = writer.Close()
		}()
		request, err := http.NewRequest(http.MethodPost, server.URL+path, reader)
		if err != nil {
			return 0, "", err
		}
		request.Header.Set("Content-Type", "application/octet-stream")
		response, err := server.Client().Do(request)
		if err != nil {
			return 0, "", err
		}
		defer response.Body.Close()
		body, err := io.ReadAll(response.Body)
		return response.StatusCode, string(body), err
	}

	status, body, err := slowPost("/upload")
	if err != nil || status != http.StatusOK || body != strings.Repeat("chunk", 4) {
		t.Fatalf("upload status=%d body=%q err=%v, want the whole slow body", status, body, err)
	}
	if status, _, err := slowPost("/json"); err == nil && status == http.StatusOK {
		t.Fatal("a slow body on an ordinary route outlived the server read timeout")
	}
}

func TestGuestBudgetLimitsGuestsButNotSignedInCallers(t *testing.T) {
	tokens := security.NewTokenManager("a-test-secret-that-is-long-enough-for-hmac-signing")
	token, err := tokens.IssueWithRole("7", "passenger")
	if err != nil {
		t.Fatalf("IssueWithRole() error = %v", err)
	}
	limiter := newTestRateLimiter(NewMemoryCounterStore(), RateLimitConfig{Guest: 2})
	routeSecurity := NewRouteSecurity(RouteSecurityDependencies{RateLimiter: limiter})

	var guestFlags []bool
	handler := routeSecurity.GuestBudget(tokens)(http.HandlerFunc(
		func(writer http.ResponseWriter, request *http.Request) {
			guestFlags = append(guestFlags, IsGuestRequest(request))
			writer.WriteHeader(http.StatusNoContent)
		},
	))
	serve := func(authorization string) int {
		request := httptest.NewRequest(http.MethodGet, "/api/v1/location/nearby", nil)
		request.RemoteAddr = "203.0.113.9:1234"
		if authorization != "" {
			request.Header.Set("Authorization", authorization)
		}
		recorder := httptest.NewRecorder()
		handler.ServeHTTP(recorder, request)
		return recorder.Code
	}

	for attempt := range 2 {
		if code := serve(""); code != http.StatusNoContent {
			t.Fatalf("guest request %d status = %d, want 204", attempt+1, code)
		}
	}
	if code := serve(""); code != http.StatusTooManyRequests {
		t.Fatalf("guest over budget status = %d, want 429", code)
	}
	if code := serve("Bearer not-a-token"); code != http.StatusTooManyRequests {
		t.Fatalf("invalid token over budget status = %d, want 429", code)
	}
	for attempt := range 3 {
		if code := serve("Bearer " + token); code != http.StatusNoContent {
			t.Fatalf("signed-in request %d status = %d, want 204", attempt+1, code)
		}
	}
	if want := []bool{true, true, false, false, false}; !slices.Equal(guestFlags, want) {
		t.Fatalf("guest flags = %v, want %v", guestFlags, want)
	}
}

func TestGuestBudgetFailsClosedWhenTheCounterIsUnavailable(t *testing.T) {
	limiter := newTestRateLimiter(failingCounterStore{}, RateLimitConfig{})
	routeSecurity := NewRouteSecurity(RouteSecurityDependencies{RateLimiter: limiter})
	handler := routeSecurity.GuestBudget(nil)(noContentHandler())

	recorder := serveRateLimitedRequest(handler, http.MethodGet, "/api/v1/fares/estimate", "203.0.113.9:1234")

	if recorder.Code == http.StatusNoContent {
		t.Fatal("guest request was served without a working counter")
	}
}

func TestAuthenticatedRoutesLimitEachAccountBehindASharedAddress(t *testing.T) {
	limiter := NewRateLimiter(RateLimiterDependencies{
		Store:  NewMemoryCounterStore(),
		Config: RateLimitConfig{Telemetry: 2},
	})
	security := NewRouteSecurity(RouteSecurityDependencies{RateLimiter: limiter})
	authenticateAs := func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			userID, _ := strconv.Atoi(request.Header.Get("X-Test-User"))
			ctx := context.WithValue(request.Context(), _principalKey, Principal{UserID: userID, Role: "driver"})
			next.ServeHTTP(writer, request.WithContext(ctx))
		})
	}
	handler := applyMiddlewareChain(
		security.Authenticated(RouteTelemetry, authenticateAs),
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.WriteHeader(http.StatusNoContent)
		}),
	)
	send := func(userID int) int {
		request := httptest.NewRequest(http.MethodPost, "/api/v1/telemetry/location", strings.NewReader(`{}`))
		request.RemoteAddr = "198.51.100.7:4000"
		request.Header.Set("X-Test-User", strconv.Itoa(userID))
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		return response.Code
	}

	for userID := 1; userID <= 9; userID++ {
		for attempt := range 2 {
			if code := send(userID); code != http.StatusNoContent {
				t.Fatalf("account %d attempt %d status = %d, want 204", userID, attempt+1, code)
			}
		}
	}
	if code := send(1); code != http.StatusTooManyRequests {
		t.Fatalf("account over its own limit status = %d, want 429", code)
	}
	if code := send(10); code != http.StatusNoContent {
		t.Fatalf("fresh account under the address ceiling status = %d, want 204", code)
	}
	if code := send(11); code != http.StatusTooManyRequests {
		t.Fatalf("shared address over its ceiling status = %d, want 429", code)
	}
}
