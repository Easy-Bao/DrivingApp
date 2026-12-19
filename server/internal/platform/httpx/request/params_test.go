package request

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/go-chi/chi/v5"
)

func requestWithURLParam(name, value string) *http.Request {
	req := httptest.NewRequest(http.MethodGet, "/", nil)
	rctx := chi.NewRouteContext()
	rctx.URLParams.Add(name, value)
	return req.WithContext(context.WithValue(req.Context(), chi.RouteCtxKey, rctx))
}

func TestPositiveIntParam(t *testing.T) {
	recorder := httptest.NewRecorder()
	id, ok := PositiveIntParam(recorder, requestWithURLParam("id", "42"), "id", "invalid ride id")
	if !ok || id != 42 {
		t.Fatalf("PositiveIntParam = (%d, %v), want (42, true)", id, ok)
	}
	if recorder.Code != http.StatusOK {
		t.Fatalf("unexpected status %d", recorder.Code)
	}

	for _, bad := range []string{"", "0", "-5", "abc", "2147483648"} {
		rec := httptest.NewRecorder()
		if gotID, gotOK := PositiveIntParam(rec, requestWithURLParam("id", bad), "id", "invalid ride id"); gotOK || gotID != 0 {
			t.Fatalf("PositiveIntParam(%q) = (%d, %v), want (0, false)", bad, gotID, gotOK)
		}
		if rec.Code != http.StatusBadRequest {
			t.Fatalf("PositiveIntParam(%q) status = %d, want 400", bad, rec.Code)
		}
	}
}

func TestPositiveInt64Param(t *testing.T) {
	recorder := httptest.NewRecorder()
	id, ok := PositiveInt64Param(recorder, requestWithURLParam("id", "4294967297"), "id", "invalid event id")
	if !ok || id != 4294967297 {
		t.Fatalf("PositiveInt64Param = (%d, %v), want (4294967297, true)", id, ok)
	}
	for _, bad := range []string{"", "0", "-5", "abc"} {
		rec := httptest.NewRecorder()
		if gotID, gotOK := PositiveInt64Param(rec, requestWithURLParam("id", bad), "id", "invalid event id"); gotOK || gotID != 0 {
			t.Fatalf("PositiveInt64Param(%q) = (%d, %v), want (0, false)", bad, gotID, gotOK)
		}
		if rec.Code != http.StatusBadRequest {
			t.Fatalf("PositiveInt64Param(%q) status = %d, want 400", bad, rec.Code)
		}
	}
}
