package http

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type stubStore struct {
	driverID int
	balance  int64
	entries  []domain.Entry
	before   int64
}

func (store *stubStore) Balance(_ context.Context, driverID int) (int64, error) {
	store.driverID = driverID
	return store.balance, nil
}

func (store *stubStore) HistorySnapshot(ctx context.Context, driverID int, limit int) (int64, []domain.Entry, error) {
	entries, err := store.Entries(ctx, driverID, 0, limit)
	return store.balance, entries, err
}

func (store *stubStore) Entries(_ context.Context, driverID int, beforeID int64, limit int) ([]domain.Entry, error) {
	store.driverID, store.before = driverID, beforeID
	if len(store.entries) > limit {
		return store.entries[:limit], nil
	}
	return store.entries, nil
}

func newTestMux(t *testing.T, store *stubStore) (*chi.Mux, *security.TokenManager) {
	t.Helper()
	verifier := security.NewTokenManager("test-secret")
	mux := chi.NewRouter()
	NewRouter(Dependencies{Service: creditapp.NewService(store), Verifier: verifier}).RegisterRoutes(mux)
	return mux, verifier
}

func authorized(t *testing.T, verifier *security.TokenManager, role, target string) *http.Request {
	t.Helper()
	request := httptest.NewRequest(http.MethodGet, target, nil)
	token, err := verifier.IssueWithRole("41", role)
	if err != nil {
		t.Fatal(err)
	}
	request.Header.Set("Authorization", "Bearer "+token)
	return request
}

func TestSummaryIsDriverOnly(t *testing.T) {
	store := &stubStore{balance: 3}
	mux, verifier := newTestMux(t, store)

	recorder := httptest.NewRecorder()
	mux.ServeHTTP(recorder, authorized(t, verifier, security.RolePassenger, "/api/v1/drivers/me/credits"))
	if recorder.Code != http.StatusForbidden {
		t.Fatalf("passenger status = %d", recorder.Code)
	}

	recorder = httptest.NewRecorder()
	mux.ServeHTTP(recorder, authorized(t, verifier, security.RoleDriver, "/api/v1/drivers/me/credits"))
	if recorder.Code != http.StatusOK {
		t.Fatalf("driver status = %d; body = %s", recorder.Code, recorder.Body.String())
	}
	var summary SummaryResponse
	if err := json.Unmarshal(recorder.Body.Bytes(), &summary); err != nil {
		t.Fatal(err)
	}
	if store.driverID != 41 || summary.Balance != 3 || summary.CanTakeBookings || summary.BookingFee != domain.BookingFee {
		t.Fatalf("driver %d summary %+v", store.driverID, summary)
	}
}

func TestEntriesReturnsNextCursor(t *testing.T) {
	rideID := 12
	createdAt := time.Date(2026, 12, 16, 3, 0, 0, 0, time.UTC)
	store := &stubStore{entries: []domain.Entry{
		{ID: 9, Kind: domain.EntryBookingFee, Amount: -5, BalanceAfter: 95, RideID: &rideID, BookingReference: "7016", CreatedAt: createdAt},
		{ID: 8, Kind: domain.EntryWelcome, Amount: 100, BalanceAfter: 100, CreatedAt: createdAt},
	}}
	mux, verifier := newTestMux(t, store)

	recorder := httptest.NewRecorder()
	mux.ServeHTTP(recorder, authorized(t, verifier, security.RoleDriver, "/api/v1/drivers/me/credits/entries?before=20&limit=1"))
	if recorder.Code != http.StatusOK {
		t.Fatalf("status = %d; body = %s", recorder.Code, recorder.Body.String())
	}
	want := `{"items":[{"id":9,"kind":"booking_fee","amount":-5,"balance_after":95,"ride_id":12,"booking_reference":"7016","created_at":"2026-12-16T03:00:00Z"}],"next_before":9}` + "\n"
	if recorder.Body.String() != want || store.before != 20 {
		t.Fatalf("body = %s before = %d", recorder.Body.String(), store.before)
	}
}

func TestEntriesRejectsInvalidCursor(t *testing.T) {
	mux, verifier := newTestMux(t, &stubStore{})

	recorder := httptest.NewRecorder()
	mux.ServeHTTP(recorder, authorized(t, verifier, security.RoleDriver, "/api/v1/drivers/me/credits/entries?before=abc"))
	if recorder.Code != http.StatusBadRequest {
		t.Fatalf("status = %d", recorder.Code)
	}
}

func TestEntriesIncludesTopUpReference(t *testing.T) {
	topUpID := int64(77)
	createdAt := time.Date(2026, 12, 16, 4, 0, 0, 0, time.UTC)
	store := &stubStore{entries: []domain.Entry{
		{
			ID:             10,
			Kind:           domain.EntryTopUp,
			Amount:         200,
			BalanceAfter:   295,
			TopUpID:        &topUpID,
			TopUpReference: "TU-ABCD2345",
			CreatedAt:      createdAt,
		},
	}}
	mux, verifier := newTestMux(t, store)

	recorder := httptest.NewRecorder()
	mux.ServeHTTP(recorder, authorized(t, verifier, security.RoleDriver, "/api/v1/drivers/me/credits/entries"))
	if recorder.Code != http.StatusOK {
		t.Fatalf("status = %d; body = %s", recorder.Code, recorder.Body.String())
	}
	want := `{"items":[{"id":10,"kind":"top_up","amount":200,"balance_after":295,"top_up_id":77,"top_up_reference":"TU-ABCD2345","created_at":"2026-12-16T04:00:00Z"}],"next_before":null}` + "\n"
	if recorder.Body.String() != want {
		t.Fatalf("body = %s, want %s", recorder.Body.String(), want)
	}
}

type creditAuditSpy struct {
	entries []middleware.AuditEntry
}

func (spy *creditAuditSpy) RecordAudit(_ context.Context, entry middleware.AuditEntry) error {
	spy.entries = append(spy.entries, entry)
	return nil
}

func TestAdminTopUpIdempotentReplayRecordsSingleAuditEvent(t *testing.T) {
	t.Parallel()

	verifier := security.NewTokenManager("credit-router-audit-test-secret")
	token, err := verifier.IssueWithRole("7", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	topUpStore := &stubTopUpStore{}
	audit := &creditAuditSpy{}
	routeSecurity := middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
		Config: middleware.DefaultSecurityConfig(),
		Idempotency: middleware.NewIdempotency(
			middleware.IdempotencyDependencies{Store: middleware.NewMemoryIdempotencyStore()},
			middleware.WithIdempotencyExpiration(time.Minute),
		),
	})
	mux := chi.NewRouter()
	mux.Use(middleware.RequestID)
	NewRouter(Dependencies{
		Service:       creditapp.NewService(&stubStore{}),
		TopUps:        creditapp.NewTopUpService(topUpStore, &stubObjects{}, http.DetectContentType),
		Verifier:      verifier,
		Authorizer:    security.NewAdminAuthorizer(""),
		RouteSecurity: routeSecurity,
		Audit:         audit,
	}).RegisterRoutes(mux)

	send := func() *httptest.ResponseRecorder {
		request := httptest.NewRequest(http.MethodPost, "/api/v1/admin/credits/top-ups/5/approve", nil)
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Idempotency-Key", "approve-topup-5")
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		return recorder
	}

	first := send()
	replay := send()
	if first.Code != http.StatusOK || replay.Code != http.StatusOK {
		t.Fatalf("statuses = (%d, %d), want (200, 200)", first.Code, replay.Code)
	}
	if len(topUpStore.reviewed) != 1 || len(audit.entries) != 1 {
		t.Fatalf("reviewed = %d, audit entries = %d, want 1 each", len(topUpStore.reviewed), len(audit.entries))
	}
}

func TestAdminReadsTheDriverNamedInThePath(t *testing.T) {
	createdAt := time.Date(2026, 12, 16, 3, 0, 0, 0, time.UTC)
	store := &stubStore{balance: 95, entries: []domain.Entry{
		{ID: 9, Kind: domain.EntryBookingFee, Amount: -5, BalanceAfter: 95, CreatedAt: createdAt},
		{ID: 8, Kind: domain.EntryWelcome, Amount: 100, BalanceAfter: 100, CreatedAt: createdAt},
	}}
	verifier := security.NewTokenManager("test-secret")
	mux := chi.NewRouter()
	NewRouter(Dependencies{
		Service:    creditapp.NewService(store),
		Verifier:   verifier,
		Authorizer: security.NewAdminAuthorizer(""),
	}).RegisterRoutes(mux)
	serve := func(request *http.Request) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		return recorder
	}
	firstPagePath := "/api/v1/admin/credits/drivers/12/entries"
	entriesPath := firstPagePath + "?before=20&limit=1"

	for _, path := range []string{firstPagePath, entriesPath} {
		if recorder := serve(httptest.NewRequest(http.MethodGet, path, nil)); recorder.Code != http.StatusUnauthorized {
			t.Fatalf("anonymous %s status = %d, want 401", path, recorder.Code)
		}
		for _, role := range []string{security.RoleDriver, security.RolePassenger} {
			if recorder := serve(authorized(t, verifier, role, path)); recorder.Code != http.StatusForbidden {
				t.Fatalf("%s %s status = %d, want 403", role, path, recorder.Code)
			}
		}
	}
	if store.driverID != 0 {
		t.Fatalf("non-admins reached the store for driver %d", store.driverID)
	}

	firstPage := serve(authorized(t, verifier, security.RoleAdmin, firstPagePath))
	if firstPage.Code != http.StatusOK || store.driverID != 12 || store.before != 0 {
		t.Fatalf("admin first page = %d for driver %d; body = %s", firstPage.Code, store.driverID, firstPage.Body.String())
	}
	var body EntryPageResponse
	if err := json.Unmarshal(firstPage.Body.Bytes(), &body); err != nil || body.Summary == nil || body.Summary.Balance != 95 || !body.Summary.CanTakeBookings || len(body.Items) != 2 {
		t.Fatalf("first page = %+v, err = %v", body, err)
	}

	store.driverID = 0
	entries := serve(authorized(t, verifier, security.RoleAdmin, entriesPath))
	want := `{"items":[{"id":9,"kind":"booking_fee","amount":-5,"balance_after":95,"created_at":"2026-12-16T03:00:00Z"}],"next_before":9}` + "\n"
	if entries.Code != http.StatusOK || entries.Body.String() != want || store.driverID != 12 || store.before != 20 {
		t.Fatalf("admin entries = %d %s for driver %d before %d", entries.Code, entries.Body.String(), store.driverID, store.before)
	}

	for _, path := range []string{
		"/api/v1/admin/credits/drivers/abc/entries",
		"/api/v1/admin/credits/drivers/0/entries",
		"/api/v1/admin/credits/drivers/12/entries?before=abc",
	} {
		if recorder := serve(authorized(t, verifier, security.RoleAdmin, path)); recorder.Code != http.StatusBadRequest {
			t.Fatalf("%s status = %d, want 400", path, recorder.Code)
		}
	}
}
