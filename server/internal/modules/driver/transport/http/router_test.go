package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type stubDocumentStore struct {
	reopened int
}

func (store *stubDocumentStore) Create(context.Context, domain.Document) (domain.Document, []string, error) {
	return domain.Document{}, nil, nil
}

func (store *stubDocumentStore) Get(context.Context, int) (domain.Document, error) {
	return domain.Document{}, nil
}

func (store *stubDocumentStore) ListByDriver(context.Context, int, int) ([]domain.Document, error) {
	return nil, nil
}

func (store *stubDocumentStore) IsDriverVerified(context.Context, int) (bool, error) {
	return false, nil
}

func (store *stubDocumentStore) ListForReview(context.Context, domain.Status, int, int) ([]domain.Document, error) {
	return nil, nil
}

func (store *stubDocumentStore) Review(context.Context, int, int, domain.ReviewDecision) (domain.Document, error) {
	return domain.Document{}, nil
}

func (store *stubDocumentStore) Reopen(_ context.Context, id int) (domain.Document, error) {
	store.reopened++
	return domain.Document{
		ID:          id,
		DriverID:    11,
		Type:        domain.DriverLicense,
		Status:      domain.Pending,
		ContentType: "image/png",
		CreatedAt:   time.Date(2026, 12, 16, 1, 0, 0, 0, time.UTC),
	}, nil
}

func (store *stubDocumentStore) RemindExpiry(context.Context, int, time.Time) (domain.Document, error) {
	return domain.Document{}, nil
}

func (store *stubDocumentStore) RemindDueExpiries(context.Context, time.Time, time.Time, time.Time) (int, error) {
	return 0, nil
}

type stubObjectStore struct{}

func (stubObjectStore) Store(context.Context, []byte) (string, error)       { return "", nil }
func (stubObjectStore) Read(context.Context, string, int64) ([]byte, error) { return nil, nil }
func (stubObjectStore) Delete(context.Context, string) error                { return nil }

type documentAuditSpy struct {
	entries []middleware.AuditEntry
}

func (spy *documentAuditSpy) RecordAudit(_ context.Context, entry middleware.AuditEntry) error {
	spy.entries = append(spy.entries, entry)
	return nil
}

func TestAdminDocumentIdempotentReplayRecordsSingleAuditEvent(t *testing.T) {
	t.Parallel()

	verifier := security.NewTokenManager("driver-router-audit-test-secret")
	token, err := verifier.IssueWithRole("7", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	store := &stubDocumentStore{}
	audit := &documentAuditSpy{}
	routeSecurity := middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
		Config: middleware.DefaultSecurityConfig(),
		Idempotency: middleware.NewIdempotency(
			middleware.IdempotencyDependencies{Store: middleware.NewMemoryIdempotencyStore()},
			middleware.WithIdempotencyExpiration(time.Minute),
		),
	})
	mux := chi.NewRouter()
	mux.Use(middleware.RequestID)
	NewRouter(RouterDependencies{
		Service:       app.NewDocumentService(app.DocumentServiceDependencies{Repository: store, Storage: stubObjectStore{}}),
		Verifier:      verifier,
		Authorizer:    security.NewAdminAuthorizer(""),
		RouteSecurity: routeSecurity,
		Audit:         audit,
	}).RegisterRoutes(mux)

	send := func() *httptest.ResponseRecorder {
		request := httptest.NewRequest(http.MethodPost, api.V1Prefix+"/admin/documents/5/reopen", strings.NewReader(""))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Idempotency-Key", "reopen-doc-5-key")
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		return recorder
	}

	first := send()
	replay := send()
	if first.Code != http.StatusOK || replay.Code != http.StatusOK {
		t.Fatalf("statuses = (%d, %d), want (200, 200)", first.Code, replay.Code)
	}
	if store.reopened != 1 || len(audit.entries) != 1 {
		t.Fatalf("reopened = %d, audit entries = %d, want 1 each", store.reopened, len(audit.entries))
	}
}
