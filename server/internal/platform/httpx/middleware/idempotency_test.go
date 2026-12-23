package middleware

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

type failingIdempotencyStore struct{}

func (failingIdempotencyStore) Get(context.Context, string) ([]byte, error) {
	return nil, errors.New("idempotency store unavailable")
}
func (failingIdempotencyStore) Set(context.Context, string, []byte, time.Duration) error {
	return errors.New("idempotency store unavailable")
}
func (failingIdempotencyStore) SetNX(context.Context, string, []byte, time.Duration) (bool, error) {
	return false, errors.New("idempotency store unavailable")
}
func (failingIdempotencyStore) DeleteIfValue(context.Context, string, []byte) error { return nil }

func newTestIdempotency(
	store IdempotencyStore,
	options ...IdempotencyOption,
) *Idempotency {
	return NewIdempotency(IdempotencyDependencies{Store: store}, options...)
}

func TestIdempotencyUsesDefaultExpirationForInvalidOption(t *testing.T) {
	idempotency := newTestIdempotency(nil, WithIdempotencyExpiration(0))
	if idempotency.expiration != _defaultIdempotencyExpiration {
		t.Fatalf("expiration = %s, want %s", idempotency.expiration, _defaultIdempotencyExpiration)
	}
}

func TestMemoryIdempotencyStoreOnlyReleasesTheCurrentLockOwner(t *testing.T) {
	store := NewMemoryIdempotencyStore()
	if err := store.Set(context.Background(), "lock", []byte("new-owner"), time.Minute); err != nil {
		t.Fatal(err)
	}

	if err := store.DeleteIfValue(context.Background(), "lock", []byte("old-owner")); err != nil {
		t.Fatal(err)
	}
	value, err := store.Get(context.Background(), "lock")
	if err != nil {
		t.Fatal(err)
	}
	if string(value) != "new-owner" {
		t.Fatalf("lock value = %q, want current owner to remain", value)
	}
}

func TestMemoryIdempotencyStorePeriodicEviction(t *testing.T) {
	store := NewMemoryIdempotencyStore()
	ctx := context.Background()
	_ = store.Set(ctx, "expired-key", []byte("val"), -time.Second)
	store.lastEviction = time.Now().Add(-2 * time.Minute)
	_ = store.Set(ctx, "fresh-key", []byte("fresh"), time.Minute)

	store.mu.Lock()
	_, found := store.entries["expired-key"]
	store.mu.Unlock()
	if found {
		t.Fatal("expected expired-key to be evicted during Set")
	}
}

func TestMemoryIdempotencyStoreCapacityBoundedEviction(t *testing.T) {
	ctx := context.Background()
	store := NewMemoryIdempotencyStoreWithCapacity(5)

	for i := 1; i <= 5; i++ {
		key := fmt.Sprintf("key-%d", i)
		_ = store.Set(ctx, key, []byte(key), time.Duration(i)*time.Hour)
	}

	store.mu.Lock()
	if len(store.entries) != 5 {
		t.Fatalf("expected 5 entries, got %d", len(store.entries))
	}
	store.mu.Unlock()

	_ = store.Set(ctx, "key-6", []byte("key-6"), 6*time.Hour)

	store.mu.Lock()
	count := len(store.entries)
	_, oldestFound := store.entries["key-1"]
	_, newestFound := store.entries["key-6"]
	store.mu.Unlock()

	if count > 5 {
		t.Fatalf("expected capacity to remain bounded <= 5, got %d", count)
	}
	if oldestFound {
		t.Fatal("expected oldest entry key-1 to be evicted when capacity was reached")
	}
	if !newestFound {
		t.Fatal("expected newest entry key-6 to be stored")
	}
}

func TestIdempotencyReplaysSuccessfulResponse(t *testing.T) {
	var calls atomic.Int32
	idempotency := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	)
	security := NewRouteSecurity(RouteSecurityDependencies{Idempotency: idempotency})
	handler := security.Middleware(RouteCommand)(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.Header().Set("Content-Type", "application/json")
			writer.WriteHeader(http.StatusCreated)
			_, _ = writer.Write([]byte(`{"created":true}`))
		}),
	)

	for index := range 2 {
		request := httptest.NewRequest(
			http.MethodPost,
			"/api/v1/rides",
			strings.NewReader(`{"fare_amount":100}`),
		)
		request.Header.Set("Idempotency-Key", "ride-key-1")
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		if response.Code != http.StatusCreated {
			t.Fatalf("request %d status = %d, want %d", index+1, response.Code, http.StatusCreated)
		}
		if body, _ := io.ReadAll(response.Body); string(body) != `{"created":true}` {
			t.Fatalf("request %d body = %s", index+1, body)
		}
	}
	if calls.Load() != 1 {
		t.Fatalf("handler calls = %d, want 1", calls.Load())
	}
}

func TestIdempotencyRejectsKeyReuseWithDifferentBody(t *testing.T) {
	store := NewMemoryIdempotencyStore()
	handler := newTestIdempotency(store, WithIdempotencyExpiration(time.Minute)).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.WriteHeader(http.StatusCreated)
		}),
	)

	first := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":100}`))
	first.Header.Set("Idempotency-Key", "ride-key-2")
	handler.ServeHTTP(httptest.NewRecorder(), first)

	second := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":200}`))
	second.Header.Set("Idempotency-Key", "ride-key-2")
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, second)
	if response.Code != http.StatusConflict {
		t.Fatalf("status = %d, want %d", response.Code, http.StatusConflict)
	}
	if code := problemCode(t, response); code != "idempotency_key_reused" {
		t.Fatalf("code = %q", code)
	}
}

func problemCode(t *testing.T, response *httptest.ResponseRecorder) string {
	t.Helper()
	var problem struct {
		Code string `json:"code"`
	}
	if err := json.Unmarshal(response.Body.Bytes(), &problem); err != nil {
		t.Fatal(err)
	}
	return problem.Code
}

func TestIdempotencyTellsARunningDuplicateToWait(t *testing.T) {
	idempotency := newTestIdempotency(NewMemoryIdempotencyStore(), WithIdempotencyExpiration(time.Minute))
	send := func(handler http.Handler) *httptest.ResponseRecorder {
		request := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":100}`))
		request.Header.Set("Idempotency-Key", "ride-key-running")
		recorder := httptest.NewRecorder()
		handler.ServeHTTP(recorder, request)
		return recorder
	}
	var duplicate *httptest.ResponseRecorder
	var calls int
	var handler http.Handler
	handler = idempotency.Middleware(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		calls++
		duplicate = send(handler)
		writer.WriteHeader(http.StatusCreated)
	}))

	if first := send(handler); first.Code != http.StatusCreated {
		t.Fatalf("first status = %d", first.Code)
	}
	if calls != 1 || duplicate.Code != http.StatusConflict || problemCode(t, duplicate) != "request_in_progress" {
		t.Fatalf("calls = %d, duplicate = %d %s", calls, duplicate.Code, duplicate.Body.String())
	}
}

func TestIdempotencyFailsClosedWhenStoreIsUnavailable(t *testing.T) {
	called := false
	handler := newTestIdempotency(
		failingIdempotencyStore{},
		WithIdempotencyExpiration(time.Minute),
	).Middleware(
		http.HandlerFunc(func(http.ResponseWriter, *http.Request) {
			called = true
		}),
	)
	request := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":100}`))
	request.Header.Set("Idempotency-Key", "ride-key-3")
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	if response.Code != http.StatusServiceUnavailable || called {
		t.Fatalf("status = %d, handler called = %t", response.Code, called)
	}
}

func TestIdempotencySkipsHighThroughputTelemetryUpdates(t *testing.T) {
	var calls atomic.Int32
	idempotency := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	)
	security := NewRouteSecurity(RouteSecurityDependencies{Idempotency: idempotency})
	handler := security.Middleware(RouteTelemetry)(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.WriteHeader(http.StatusAccepted)
		}),
	)

	for index := range 2 {
		request := httptest.NewRequest(
			http.MethodPost,
			"/api/v1/telemetry/location",
			strings.NewReader(`{"lat":7.8,"lng":123.4}`),
		)
		request.Header.Set("Idempotency-Key", "telemetry-key")
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		if response.Code != http.StatusAccepted {
			t.Fatalf("request %d status = %d, want %d", index+1, response.Code, http.StatusAccepted)
		}
	}
	if calls.Load() != 2 {
		t.Fatalf("telemetry handler calls = %d, want 2", calls.Load())
	}
}

func TestRoutePoliciesExcludeNonCommandRequestsFromIdempotency(t *testing.T) {
	for _, test := range []struct {
		name   string
		policy RoutePolicy
		method string
	}{
		{name: "authentication", policy: RouteAuthentication, method: http.MethodPost},
		{name: "location query", policy: RouteLocationQuery, method: http.MethodPost},
		{name: "fare query", policy: RouteFareQuery, method: http.MethodPost},
		{name: "document upload", policy: RouteDocumentUpload, method: http.MethodPost},
		{name: "online presence", policy: RouteOnlinePresence, method: http.MethodPost},
	} {
		t.Run(test.name, func(t *testing.T) {
			var calls atomic.Int32
			idempotency := newTestIdempotency(
				NewMemoryIdempotencyStore(),
				WithIdempotencyExpiration(time.Minute),
			)
			security := NewRouteSecurity(RouteSecurityDependencies{Idempotency: idempotency})
			handler := security.Middleware(test.policy)(
				http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
					calls.Add(1)
					writer.WriteHeader(http.StatusOK)
				}),
			)
			for range 2 {
				request := httptest.NewRequest(test.method, "/route", strings.NewReader(`{"value":true}`))
				request.Header.Set("Idempotency-Key", "excluded-request-key")
				handler.ServeHTTP(httptest.NewRecorder(), request)
			}
			if calls.Load() != 2 {
				t.Fatalf("handler calls = %d, want 2", calls.Load())
			}
		})
	}
}

func TestIdempotencyScopesKeysToAuthorizationAndQuery(t *testing.T) {
	var calls atomic.Int32
	handler := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.WriteHeader(http.StatusCreated)
		}),
	)

	for _, token := range []string{"Bearer first", "Bearer second"} {
		request := httptest.NewRequest(
			http.MethodPost,
			"/api/v1/rides?mode=direct",
			strings.NewReader(`{"fare_amount":100}`),
		)
		request.Header.Set("Authorization", token)
		request.Header.Set("Idempotency-Key", "scoped-key")
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		if response.Code != http.StatusCreated {
			t.Fatalf("token %q status = %d, want %d", token, response.Code, http.StatusCreated)
		}
	}
	if calls.Load() != 2 {
		t.Fatalf("scoped handler calls = %d, want 2", calls.Load())
	}
}

func TestIdempotencyDoesNotCacheClientErrors(t *testing.T) {
	var calls atomic.Int32
	handler := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			count := calls.Add(1)
			if count == 1 {
				writer.WriteHeader(http.StatusBadRequest)
				_, _ = writer.Write([]byte(`{"error":"bad request"}`))
				return
			}
			writer.WriteHeader(http.StatusOK)
			_, _ = writer.Write([]byte(`{"success":true}`))
		}),
	)

	request1 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":100}`))
	request1.Header.Set("Idempotency-Key", "retry-key-after-400")
	res1 := httptest.NewRecorder()
	handler.ServeHTTP(res1, request1)
	if res1.Code != http.StatusBadRequest {
		t.Fatalf("first request code = %d, want %d", res1.Code, http.StatusBadRequest)
	}

	request2 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":100}`))
	request2.Header.Set("Idempotency-Key", "retry-key-after-400")
	res2 := httptest.NewRecorder()
	handler.ServeHTTP(res2, request2)
	if res2.Code != http.StatusOK {
		t.Fatalf("second request code = %d, want %d", res2.Code, http.StatusOK)
	}
	if calls.Load() != 2 {
		t.Fatalf("expected 2 handler calls, got %d", calls.Load())
	}
}

func TestIdempotencyScopesKeysToPrincipalIdentity(t *testing.T) {
	var calls atomic.Int32
	handler := newTestIdempotency(
		NewMemoryIdempotencyStore(),
		WithIdempotencyExpiration(time.Minute),
	).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.WriteHeader(http.StatusOK)
			_, _ = writer.Write([]byte(`{"ok":true}`))
		}),
	)

	ctx := context.WithValue(context.Background(), _principalKey, Principal{UserID: 42, Role: "passenger"})
	for _, token := range []string{"Bearer old-jwt", "Bearer refreshed-jwt"} {
		request := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare_amount":100}`))
		request = request.WithContext(ctx)
		request.Header.Set("Authorization", token)
		request.Header.Set("Idempotency-Key", "principal-scoped-key")
		res := httptest.NewRecorder()
		handler.ServeHTTP(res, request)
		if res.Code != http.StatusOK {
			t.Fatalf("status = %d, want %d", res.Code, http.StatusOK)
		}
	}
	if calls.Load() != 1 {
		t.Fatalf("expected 1 call (cached replay), got %d", calls.Load())
	}
}

type raceIdempotencyStore struct {
	IdempotencyStore
	onSetNX func(ctx context.Context, key string)
}

func (s *raceIdempotencyStore) SetNX(ctx context.Context, key string, value []byte, expiration time.Duration) (bool, error) {
	if s.onSetNX != nil {
		s.onSetNX(ctx, key)
	}
	return s.IdempotencyStore.SetNX(ctx, key, value, expiration)
}

func TestIdempotencyRechecksResultAfterLockAcquisition(t *testing.T) {
	memStore := NewMemoryIdempotencyStore()
	var calls atomic.Int32

	store := &raceIdempotencyStore{
		IdempotencyStore: memStore,
	}

	idempotency := newTestIdempotency(store, WithIdempotencyExpiration(time.Minute))
	security := NewRouteSecurity(RouteSecurityDependencies{Idempotency: idempotency})
	handler := security.Middleware(RouteCommand)(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.Header().Set("Content-Type", "application/json")
			writer.WriteHeader(http.StatusCreated)
			_, _ = writer.Write([]byte(`{"created":true}`))
		}),
	)

	requestBody := []byte(`{"fare_amount":100}`)
	request := httptest.NewRequest(http.MethodPost, "/api/v1/rides", bytes.NewReader(requestBody))
	request.Header.Set("Idempotency-Key", "race-key-1")

	store.onSetNX = func(ctx context.Context, key string) {
		resultKey := strings.TrimSuffix(key, ":lock") + ":result"
		record, _ := json.Marshal(idempotentResponse{
			Fingerprint: requestFingerprint(request, requestBody),
			Status:      http.StatusCreated,
			Headers:     map[string][]string{"Content-Type": {"application/json"}},
			Body:        []byte(`{"created":true}`),
		})
		_ = memStore.Set(ctx, resultKey, record, time.Minute)
	}

	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)

	if response.Code != http.StatusCreated {
		t.Fatalf("status = %d, want %d", response.Code, http.StatusCreated)
	}
	if calls.Load() != 0 {
		t.Fatalf("handler calls = %d, want 0 (replayed from rechecked result)", calls.Load())
	}
}

func TestIdempotencySkipsCachingLargeResponseBody(t *testing.T) {
	memStore := NewMemoryIdempotencyStore()
	var calls atomic.Int32
	handler := newTestIdempotency(memStore, WithIdempotencyExpiration(time.Minute)).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.WriteHeader(http.StatusOK)
			chunk := make([]byte, 1<<20)
			for range 11 {
				_, _ = writer.Write(chunk)
			}
		}),
	)

	for range 2 {
		req := httptest.NewRequest(http.MethodPost, "/api/v1/large", nil)
		req.Header.Set("Idempotency-Key", "large-response-key")
		res := httptest.NewRecorder()
		handler.ServeHTTP(res, req)

		if res.Code != http.StatusOK {
			t.Fatalf("status = %d, want %d", res.Code, http.StatusOK)
		}
	}

	if calls.Load() != 2 {
		t.Fatalf("handler calls = %d, want 2 (uncached)", calls.Load())
	}
}

type mockFlusherRecorder struct {
	*httptest.ResponseRecorder
	flushed bool
}

func (m *mockFlusherRecorder) Flush() {
	m.flushed = true
}

func TestIdempotencyResponseWriterUnwrapAndFlush(t *testing.T) {
	inner := &mockFlusherRecorder{ResponseRecorder: httptest.NewRecorder()}
	writer := &idempotentResponseWriter{ResponseWriter: inner}

	if writer.Unwrap() != inner {
		t.Fatal("expected Unwrap() to return underlying ResponseWriter")
	}

	rc := http.NewResponseController(writer)
	if err := rc.Flush(); err != nil {
		t.Fatalf("Flush() error = %v", err)
	}
	if !inner.flushed {
		t.Fatal("expected underlying flusher to be invoked")
	}
}

type failingReadCloser struct{}

func (failingReadCloser) Read([]byte) (int, error) { return 0, io.ErrUnexpectedEOF }
func (failingReadCloser) Close() error             { return nil }

func TestIdempotencyDistinguishesReadErrorFromBodyTooLarge(t *testing.T) {
	handler := newTestIdempotency(NewMemoryIdempotencyStore()).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.WriteHeader(http.StatusOK)
		}),
	)
	req := httptest.NewRequest(http.MethodPost, "/api/v1/rides", failingReadCloser{})
	req.Header.Set("Idempotency-Key", "read-error-key-1")
	res := httptest.NewRecorder()
	handler.ServeHTTP(res, req)
	if res.Code != http.StatusBadRequest {
		t.Fatalf("body read error status = %d, want 400", res.Code)
	}
}

func TestIdempotencyDoesNotLeakCORSOrHSTSHeadersAcrossReplays(t *testing.T) {
	handler := newTestIdempotency(NewMemoryIdempotencyStore()).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			writer.Header().Set("Content-Type", "application/json")
			writer.Header().Set("Location", "/api/v1/rides/99")
			writer.Header().Set("Access-Control-Allow-Origin", "https://origin-a.example")
			writer.Header().Set("Strict-Transport-Security", "max-age=31536000")
			writer.WriteHeader(http.StatusCreated)
			_, _ = writer.Write([]byte(`{"id":99}`))
		}),
	)
	req1 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":100}`))
	req1.Header.Set("Idempotency-Key", "cors-header-test-key")
	handler.ServeHTTP(httptest.NewRecorder(), req1)

	req2 := httptest.NewRequest(http.MethodPost, "/api/v1/rides", strings.NewReader(`{"fare":100}`))
	req2.Header.Set("Idempotency-Key", "cors-header-test-key")
	res2 := httptest.NewRecorder()
	handler.ServeHTTP(res2, req2)

	if res2.Header().Get("Content-Type") != "application/json" || res2.Header().Get("Location") != "/api/v1/rides/99" {
		t.Fatalf("representation headers missing on replay: %v", res2.Header())
	}
	if res2.Header().Get("Access-Control-Allow-Origin") != "" || res2.Header().Get("Strict-Transport-Security") != "" {
		t.Fatalf("non-representation security/CORS headers leaked on replay: %v", res2.Header())
	}
}

func TestMemoryIdempotencyStoreEnforcesSingleItemCapacity(t *testing.T) {
	store := NewMemoryIdempotencyStoreWithCapacity(1)
	_ = store.Set(context.Background(), "k1", []byte("v1"), time.Hour)
	_ = store.Set(context.Background(), "k2", []byte("v2"), 2*time.Hour)
	store.mu.Lock()
	count := len(store.entries)
	store.mu.Unlock()
	if count != 1 {
		t.Fatalf("store entries = %d, want 1", count)
	}
}

func TestIdempotencyRefusesKeyReuseOnAnotherRoute(t *testing.T) {
	var calls atomic.Int32
	handler := newTestIdempotency(NewMemoryIdempotencyStore()).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.WriteHeader(http.StatusCreated)
		}),
	)
	for index, target := range []string{"/api/v1/bids", "/api/v1/rides/1/cancel"} {
		request := httptest.NewRequest(http.MethodPost, target, strings.NewReader(`{}`))
		request.Header.Set("Authorization", "Bearer same")
		request.Header.Set("Idempotency-Key", "shared-key-1")
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		want := http.StatusCreated
		if index == 1 {
			want = http.StatusConflict
		}
		if response.Code != want {
			t.Fatalf("request to %s status = %d, want %d", target, response.Code, want)
		}
	}
	if calls.Load() != 1 {
		t.Fatalf("handler calls = %d, want 1", calls.Load())
	}
}

type unstorableResultStore struct {
	*MemoryIdempotencyStore
}

func (store unstorableResultStore) Set(ctx context.Context, key string, value []byte, expiration time.Duration) error {
	if strings.HasSuffix(key, ":result") {
		return errors.New("result write failed")
	}
	return store.MemoryIdempotencyStore.Set(ctx, key, value, expiration)
}

func TestIdempotencyHoldsTheLockWhenTheResultCannotBeStored(t *testing.T) {
	var calls atomic.Int32
	handler := newTestIdempotency(unstorableResultStore{NewMemoryIdempotencyStore()}).Middleware(
		http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
			calls.Add(1)
			writer.WriteHeader(http.StatusCreated)
		}),
	)
	codes := make([]int, 0, 2)
	for range 2 {
		request := httptest.NewRequest(http.MethodPost, "/api/v1/bids", strings.NewReader(`{}`))
		request.Header.Set("Idempotency-Key", "unstored-key")
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		codes = append(codes, response.Code)
	}
	if calls.Load() != 1 || codes[1] != http.StatusConflict {
		t.Fatalf("calls = %d, statuses = %v; want one run and a conflict on retry", calls.Load(), codes)
	}
}

func TestIdempotentRecordsStoreRawBodiesAndReadLegacyRecords(t *testing.T) {
	body := []byte("{\"line\":\"one\ntwo\"}")
	record, err := encodeIdempotentResponse(idempotentResponse{
		Fingerprint: "print",
		Status:      http.StatusCreated,
		Headers:     map[string][]string{"Content-Type": {"application/json"}},
		Body:        body,
	})
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.HasSuffix(record, body) {
		t.Fatalf("record does not end with the raw body: %q", record)
	}
	decoded, err := decodeIdempotentResponse(record)
	if err != nil || decoded.Status != http.StatusCreated || !bytes.Equal(decoded.Body, body) ||
		decoded.Headers["Content-Type"][0] != "application/json" {
		t.Fatalf("decoded record = %+v, %v", decoded, err)
	}
	legacy, err := json.Marshal(idempotentResponse{Fingerprint: "print", Status: http.StatusOK, Body: body})
	if err != nil {
		t.Fatal(err)
	}
	decoded, err = decodeIdempotentResponse(legacy)
	if err != nil || decoded.Status != http.StatusOK || !bytes.Equal(decoded.Body, body) {
		t.Fatalf("decoded legacy record = %+v, %v", decoded, err)
	}
}
