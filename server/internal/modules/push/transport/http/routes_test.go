package http_test

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	pushhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/transport/http"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type deviceStoreStub struct {
	saved   []domain.Device
	removed []string
}

func (stub *deviceStoreStub) SaveDevice(_ context.Context, device domain.Device, _ int) error {
	stub.saved = append(stub.saved, device)
	return nil
}

func (stub *deviceStoreStub) RemoveDevice(_ context.Context, userID int, token string) error {
	stub.removed = append(stub.removed, token)
	return nil
}

func newTestRouter(t *testing.T) (*chi.Mux, *deviceStoreStub, string) {
	t.Helper()
	verifier := security.NewTokenManager("push-route-test-secret")
	token, err := verifier.IssueWithRole("12", security.RoleDriver)
	if err != nil {
		t.Fatalf("issue token: %v", err)
	}
	store := &deviceStoreStub{}
	mux := chi.NewRouter()
	pushhttp.NewRouter(pushhttp.Dependencies{
		Devices:  application.NewDeviceService(store),
		Verifier: verifier,
	}).RegisterRoutes(mux)
	return mux, store, token
}

func serve(mux *chi.Mux, method, body, token string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(method, api.V1Prefix+"/users/me/push-device", strings.NewReader(body))
	if token != "" {
		request.Header.Set("Authorization", "Bearer "+token)
	}
	recorder := httptest.NewRecorder()
	mux.ServeHTTP(recorder, request)
	return recorder
}

func TestRegisterDeviceStoresTokenForCaller(t *testing.T) {
	mux, store, token := newTestRouter(t)
	response := serve(mux, http.MethodPut, `{"token":"fcm-token","platform":"android"}`, token)
	if response.Code != http.StatusNoContent {
		t.Fatalf("status = %d body = %s", response.Code, response.Body.String())
	}
	if len(store.saved) != 1 || store.saved[0].UserID != 12 || store.saved[0].Token != "fcm-token" {
		t.Fatalf("saved = %+v", store.saved)
	}
}

func TestRegisterDeviceRejectsInvalidInput(t *testing.T) {
	mux, store, token := newTestRouter(t)
	for _, body := range []string{`{"token":"","platform":"android"}`, `{"token":"a","platform":"web"}`, `{"token":"a","extra":1}`} {
		if response := serve(mux, http.MethodPut, body, token); response.Code != http.StatusBadRequest {
			t.Fatalf("body %s status = %d", body, response.Code)
		}
	}
	if len(store.saved) != 0 {
		t.Fatalf("saved = %+v", store.saved)
	}
}

func TestRemoveDeviceDeletesCallerToken(t *testing.T) {
	mux, store, token := newTestRouter(t)
	response := serve(mux, http.MethodDelete, `{"token":"fcm-token"}`, token)
	if response.Code != http.StatusNoContent || len(store.removed) != 1 {
		t.Fatalf("status = %d removed = %v", response.Code, store.removed)
	}
}

func TestDeviceRoutesRequireAuthentication(t *testing.T) {
	mux, _, _ := newTestRouter(t)
	if response := serve(mux, http.MethodPut, `{"token":"a","platform":"android"}`, ""); response.Code != http.StatusUnauthorized {
		t.Fatalf("status = %d", response.Code)
	}
}
