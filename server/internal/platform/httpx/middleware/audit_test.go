package middleware

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type auditRecorderStub struct {
	entries []AuditEntry
	ctxErr  error
}

func (stub *auditRecorderStub) RecordAudit(ctx context.Context, entry AuditEntry) error {
	stub.entries = append(stub.entries, entry)
	stub.ctxErr = ctx.Err()
	return nil
}

func TestAuditRecordsOnlySuccessfulSignedInChanges(t *testing.T) {
	manager := security.NewTokenManager("audit-middleware-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	recorder := &auditRecorderStub{}
	router := chi.NewRouter()
	router.Use(RequestID)
	router.With(RequireAuth(manager), Audit(recorder, nil, "settlement.resolved", "settlement")).
		Post("/settlements/{id}/resolve", func(w http.ResponseWriter, r *http.Request) {
			if chi.URLParam(r, "id") == "404" {
				w.WriteHeader(http.StatusNotFound)
				return
			}
			w.WriteHeader(http.StatusNoContent)
		})

	send := func(path, requestID string) int {
		request := httptest.NewRequest(http.MethodPost, path, nil)
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("X-Request-ID", requestID)
		writer := httptest.NewRecorder()
		router.ServeHTTP(writer, request)
		return writer.Code
	}

	if code := send("/settlements/16/resolve", "req-aaaaaaaa"); code != http.StatusNoContent {
		t.Fatalf("status = %d", code)
	}
	if code := send("/settlements/404/resolve", "req-bbbbbbbb"); code != http.StatusNotFound {
		t.Fatalf("status = %d", code)
	}
	if len(recorder.entries) != 1 {
		t.Fatalf("entries = %+v", recorder.entries)
	}
	entry := recorder.entries[0]
	if entry.ActorID != 9 || entry.Action != "settlement.resolved" || entry.TargetType != "settlement" ||
		entry.TargetID != "16" || entry.RequestID == "" || recorder.ctxErr != nil {
		t.Fatalf("entry = %+v, ctx err = %v", entry, recorder.ctxErr)
	}
}

func TestAuditWithoutRecorderPassesThrough(t *testing.T) {
	called := false
	handler := Audit(nil, nil, "pricing.updated", "pricing")(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		called = true
		w.WriteHeader(http.StatusOK)
	}))
	handler.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodPut, "/pricing", nil))
	if !called {
		t.Fatal("handler was not called")
	}
}
