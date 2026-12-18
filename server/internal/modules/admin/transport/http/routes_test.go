package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type routeAuditSpy struct {
	entries []middleware.AuditEntry
}

func (spy *routeAuditSpy) RecordAudit(_ context.Context, entry middleware.AuditEntry) error {
	spy.entries = append(spy.entries, entry)
	return nil
}

func TestAdminRouterSeparatesReadAndCommandPoliciesAndDeduplicatesIdempotentAudit(t *testing.T) {
	t.Parallel()

	verifier := security.NewTokenManager("admin-router-security-test-secret")
	token, err := verifier.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	rateLimits := middleware.DefaultRateLimitConfig()
	rateLimits.Read = 5
	rateLimits.Mutation = 2
	routeSecurity := middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
		Config: middleware.DefaultSecurityConfig(),
		RateLimiter: middleware.NewRateLimiter(middleware.RateLimiterDependencies{
			Store:  middleware.NewMemoryCounterStore(),
			Config: rateLimits,
		}),
		Idempotency: middleware.NewIdempotency(
			middleware.IdempotencyDependencies{Store: middleware.NewMemoryIdempotencyStore()},
			middleware.WithIdempotencyExpiration(time.Minute),
		),
	})
	audit := &routeAuditSpy{}
	accounts := accountReaderStub{9: {ID: 9, Name: "Ops", Email: "ops@example.test", Role: "admin", Status: "active"}}
	users := &userStoreStub{suspended: map[int]string{}}

	mux := chi.NewRouter()
	mux.Use(middleware.RequestID)
	NewRouter(RouterDependencies{
		Services: Services{
			Accounts: adminapp.NewAccountService(accounts),
			Users:    adminapp.NewUserService(users),
		},
		Verifier:      verifier,
		Authorizer:    security.NewAdminAuthorizer(""),
		Audit:         audit,
		RouteSecurity: routeSecurity,
	}).RegisterRoutes(mux)

	send := func(method, path, body, idempotencyKey string) *httptest.ResponseRecorder {
		request := httptest.NewRequest(method, path, strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		if idempotencyKey != "" {
			request.Header.Set("Idempotency-Key", idempotencyKey)
		}
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, request)
		return recorder
	}

	first := send(http.MethodPatch, api.V1Prefix+"/admin/me", `{"name":"Ops Lead"}`, "admin-rename-1234")
	if first.Code != http.StatusOK {
		t.Fatalf("first rename = %d %s", first.Code, first.Body.String())
	}
	replay := send(http.MethodPatch, api.V1Prefix+"/admin/me", `{"name":"Ops Lead"}`, "admin-rename-1234")
	if replay.Code != http.StatusOK || replay.Body.String() != first.Body.String() {
		t.Fatalf("replayed rename = %d %s", replay.Code, replay.Body.String())
	}
	if len(audit.entries) != 1 {
		t.Fatalf("audit entries after idempotent replay = %d, want 1 (%+v)", len(audit.entries), audit.entries)
	}

	// Third command within the window hits the Mutation=2 command limit, while reads stay on the Read=5 budget.
	limited := send(http.MethodPost, api.V1Prefix+"/admin/drivers/12/suspend", `{"reason":"Review"}`, "")
	if limited.Code != http.StatusTooManyRequests {
		t.Fatalf("third command status = %d, want 429", limited.Code)
	}
	read := send(http.MethodGet, api.V1Prefix+"/admin/me", "", "")
	if read.Code != http.StatusOK {
		t.Fatalf("read after command limit = %d %s, want 200", read.Code, read.Body.String())
	}
}
