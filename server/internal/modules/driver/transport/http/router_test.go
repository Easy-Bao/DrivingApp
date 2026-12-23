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

func (store *stubDocumentStore) Get(_ context.Context, id int) (domain.Document, error) {
	if id != 5 {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	return domain.Document{ID: id, DriverID: 11, Type: domain.DriverLicense, ContentType: "image/png"}, nil
}

func (store *stubDocumentStore) ListByDriver(context.Context, int, int) ([]domain.Document, error) {
	return nil, nil
}

func (store *stubDocumentStore) DriverPhotoForPassenger(
	_ context.Context,
	driverID int,
	passengerID int,
) (domain.Document, error) {
	if driverID != 11 || passengerID != 21 {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	return domain.Document{ID: 8, DriverID: driverID, Type: domain.FacePhoto, ContentType: "image/png"}, nil
}

func (store *stubDocumentStore) DriverStanding(context.Context, int) (domain.Standing, error) {
	return domain.Standing{Verified: false, CanGoOnline: false}, nil
}

func (store *stubDocumentStore) ListForReview(context.Context, domain.Status, int, int) ([]domain.Document, error) {
	return nil, nil
}

func (store *stubDocumentStore) Review(context.Context, int, int, domain.ReviewDecision) (domain.Document, *domain.ApprovedDriver, error) {
	return domain.Document{}, nil, nil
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

func (stubObjectStore) Store(context.Context, []byte) (string, error) { return "", nil }
func (stubObjectStore) Read(context.Context, string, int64) ([]byte, error) {
	return []byte("\x89PNG\r\n\x1a\n"), nil
}
func (stubObjectStore) Delete(context.Context, string) error { return nil }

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

func TestOpeningADocumentAsAdminIsAudited(t *testing.T) {
	t.Parallel()

	verifier := security.NewTokenManager("driver-router-view-audit-test-secret")
	token, err := verifier.IssueWithRole("7", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	audit := &documentAuditSpy{}
	mux := chi.NewRouter()
	NewRouter(RouterDependencies{
		Service: app.NewDocumentService(
			app.DocumentServiceDependencies{Repository: &stubDocumentStore{}, Storage: stubObjectStore{}},
			app.WithContentTypeDetector(http.DetectContentType),
		),
		Verifier:   verifier,
		Authorizer: security.NewAdminAuthorizer(""),
		RouteSecurity: middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
			Config: middleware.DefaultSecurityConfig(),
		}),
		Audit: audit,
	}).RegisterRoutes(mux)

	for id, want := range map[string]int{"5": http.StatusOK, "6": http.StatusNotFound} {
		request := httptest.NewRequest(http.MethodGet, api.V1Prefix+"/admin/documents/"+id+"/content", nil)
		request.Header.Set("Authorization", "Bearer "+token)
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		if recorder.Code != want {
			t.Fatalf("document %s status = %d, want %d", id, recorder.Code, want)
		}
	}
	if len(audit.entries) != 1 {
		t.Fatalf("audit entries = %#v, want only the opened document", audit.entries)
	}
	if entry := audit.entries[0]; entry.ActorID != 7 || entry.Action != "document.viewed" || entry.TargetID != "5" {
		t.Fatalf("audit entry = %#v", entry)
	}
}

func TestOldUploadAddressSharesTheAccountLimit(t *testing.T) {
	t.Parallel()

	verifier := security.NewTokenManager("driver-router-upload-limit-test-secret")
	token, err := verifier.IssueWithRole("11", security.RoleDriver)
	if err != nil {
		t.Fatal(err)
	}
	limits := middleware.DefaultRateLimitConfig()
	limits.Upload = 1
	mux := chi.NewRouter()
	NewRouter(RouterDependencies{
		Service: app.NewDocumentService(
			app.DocumentServiceDependencies{Repository: &stubDocumentStore{}, Storage: stubObjectStore{}},
		),
		Verifier:   verifier,
		Authorizer: security.NewAdminAuthorizer(""),
		RouteSecurity: middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
			Config: middleware.DefaultSecurityConfig(),
			RateLimiter: middleware.NewRateLimiter(middleware.RateLimiterDependencies{
				Store:  middleware.NewMemoryCounterStore(),
				Config: limits,
			}),
		}),
	}).RegisterRoutes(mux)

	send := func(path, address string) *httptest.ResponseRecorder {
		request := httptest.NewRequest(http.MethodPost, api.V1Prefix+path, strings.NewReader("{}"))
		request.RemoteAddr = address
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		return recorder
	}
	if first := send("/drivers/me/documents", "198.51.100.1:1000"); first.Code == http.StatusTooManyRequests {
		t.Fatal("first upload was limited")
	}
	if second := send("/driver/documents", "198.51.100.2:1000"); second.Code != http.StatusTooManyRequests {
		t.Fatalf("upload through the old address = %d, want 429", second.Code)
	}
}

func TestDriverPhotoIsOnlyForPassengersOfThatDriver(t *testing.T) {
	t.Parallel()

	verifier := security.NewTokenManager("driver-router-photo-test-secret")
	mux := chi.NewRouter()
	NewRouter(RouterDependencies{
		Service: app.NewDocumentService(
			app.DocumentServiceDependencies{Repository: &stubDocumentStore{}, Storage: stubObjectStore{}},
			app.WithContentTypeDetector(http.DetectContentType),
		),
		Verifier:   verifier,
		Authorizer: security.NewAdminAuthorizer(""),
		RouteSecurity: middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
			Config: middleware.DefaultSecurityConfig(),
		}),
	}).RegisterRoutes(mux)

	for _, test := range []struct {
		name, userID, role string
		want               int
	}{
		{"passenger with a trip", "21", security.RolePassenger, http.StatusOK},
		{"passenger without a trip", "22", security.RolePassenger, http.StatusNotFound},
		{"another driver", "21", security.RoleDriver, http.StatusForbidden},
	} {
		token, err := verifier.IssueWithRole(test.userID, test.role)
		if err != nil {
			t.Fatal(err)
		}
		request := httptest.NewRequest(http.MethodGet, api.V1Prefix+"/drivers/11/photo", nil)
		request.Header.Set("Authorization", "Bearer "+token)
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		if recorder.Code != test.want {
			t.Errorf("%s: status = %d, want %d", test.name, recorder.Code, test.want)
		}
		if test.want == http.StatusOK && recorder.Header().Get("Cache-Control") != "private, no-store" {
			t.Errorf("%s: cache control = %q", test.name, recorder.Header().Get("Cache-Control"))
		}
	}
}
