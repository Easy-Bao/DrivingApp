package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/go-chi/chi/v5"
)

const testSetupToken = "setup-token-for-tests-0123456789abcdef"

type setupStoreStub struct {
	admins []domain.AdminSetup
	hashes []string
	taken  map[string]bool
}

func (store *setupStoreStub) AdminAccountExists(context.Context) (bool, error) {
	return len(store.admins) > 0, nil
}

func (store *setupStoreStub) CreateFirstAdmin(
	_ context.Context,
	setup domain.AdminSetup,
	passwordHash, _ string,
) (int, error) {
	if len(store.admins) > 0 {
		return 0, domain.ErrAdminSetupClosed
	}
	if store.taken[setup.Email] {
		return 0, domain.ErrAdminSetupEmailTaken
	}
	if store.taken[setup.Phone] {
		return 0, domain.ErrAdminSetupPhoneTaken
	}
	store.admins = append(store.admins, setup)
	store.hashes = append(store.hashes, passwordHash)
	return 41, nil
}

func setupRouter(store *setupStoreStub, token string) chi.Router {
	hash := func(password string) (string, error) { return "hashed:" + password, nil }
	router := NewRouter(RouterDependencies{
		Services:   Services{Setup: adminapp.NewSetupService(store, hash)},
		SetupToken: token,
	})
	mux := chi.NewRouter()
	router.RegisterRoutes(mux)
	return mux
}

func postSetup(mux http.Handler, token, body string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(http.MethodPost, api.V1Prefix+"/admin/setup", strings.NewReader(body))
	request.Header.Set("Content-Type", "application/json")
	if token != "" {
		request.Header.Set(AdminSetupTokenHeader, token)
	}
	writer := httptest.NewRecorder()
	mux.ServeHTTP(writer, request)
	return writer
}

func setupStatus(mux http.Handler, token string) int {
	request := httptest.NewRequest(http.MethodGet, api.V1Prefix+"/admin/setup", nil)
	if token != "" {
		request.Header.Set(AdminSetupTokenHeader, token)
	}
	writer := httptest.NewRecorder()
	mux.ServeHTTP(writer, request)
	return writer.Code
}

const validSetupBody = `{"email":" Ops@Example.TEST ","name":"Ops Admin","phone":"+639171234567","password":"correct-horse"}`

func TestSetupAdminCreatesTheFirstAdminOnce(t *testing.T) {
	store := &setupStoreStub{}
	mux := setupRouter(store, testSetupToken)

	if status := setupStatus(mux, testSetupToken); status != http.StatusNoContent {
		t.Fatalf("setup status before the first admin = %d, want 204", status)
	}
	first := postSetup(mux, testSetupToken, validSetupBody)
	if first.Code != http.StatusCreated {
		t.Fatalf("first setup status = %d, body %s", first.Code, first.Body.String())
	}
	if got := strings.TrimSpace(first.Body.String()); got != `{"id":41,"email":"ops@example.test","name":"Ops Admin"}` {
		t.Fatalf("first setup body = %s", got)
	}
	if store.hashes[0] != "hashed:correct-horse" || strings.Contains(first.Body.String(), "correct-horse") {
		t.Fatal("the password must be hashed and never echoed")
	}

	second := postSetup(mux, testSetupToken, validSetupBody)
	if status := setupStatus(mux, testSetupToken); status != http.StatusConflict {
		t.Fatalf("setup status after the first admin = %d, want 409", status)
	}
	if second.Code != http.StatusConflict {
		t.Fatalf("second setup status = %d, want 409", second.Code)
	}
}

func TestSetupAdminRequiresTheToken(t *testing.T) {
	store := &setupStoreStub{}
	mux := setupRouter(store, testSetupToken)
	for _, token := range []string{"", "wrong-token", testSetupToken + "x"} {
		if writer := postSetup(mux, token, validSetupBody); writer.Code != http.StatusForbidden {
			t.Fatalf("token %q status = %d, want 403", token, writer.Code)
		}
		if status := setupStatus(mux, token); status != http.StatusForbidden {
			t.Fatalf("token %q setup status = %d, want 403", token, status)
		}
	}
	if len(store.admins) != 0 {
		t.Fatal("no admin may be created without the token")
	}
}

func TestSetupAdminIsHiddenWithoutAConfiguredToken(t *testing.T) {
	for _, token := range []string{"", "too-short"} {
		mux := setupRouter(&setupStoreStub{}, token)
		if writer := postSetup(mux, token, validSetupBody); writer.Code != http.StatusNotFound {
			t.Fatalf("configured token %q status = %d, want 404", token, writer.Code)
		}
	}
}

func TestSetupAdminRejectsInvalidDetails(t *testing.T) {
	store := &setupStoreStub{taken: map[string]bool{"taken@example.test": true, "+639170000009": true}}
	mux := setupRouter(store, testSetupToken)
	for body, want := range map[string]int{
		`{"email":"nope","name":"Ops","phone":"+639171234567","password":"correct-horse"}`:               http.StatusUnprocessableEntity,
		`{"email":"ops@example.test","name":"Ops","phone":"09171234567","password":"correct-horse"}`:     http.StatusUnprocessableEntity,
		`{"email":"ops@example.test","name":"Ops","phone":"+639171234567","password":"short"}`:           http.StatusUnprocessableEntity,
		`{"email":"taken@example.test","name":"Ops","phone":"+639171234567","password":"correct-horse"}`: http.StatusConflict,
		`{"email":`: http.StatusBadRequest,
	} {
		if writer := postSetup(mux, testSetupToken, body); writer.Code != want {
			t.Fatalf("body %s status = %d, want %d", body, writer.Code, want)
		}
	}
}

func TestSetupAdminNamesTheContactThatIsTaken(t *testing.T) {
	store := &setupStoreStub{taken: map[string]bool{"taken@example.test": true, "+639170000009": true}}
	mux := setupRouter(store, testSetupToken)
	for body, want := range map[string]string{
		`{"email":"taken@example.test","name":"Ops","phone":"+639171234567","password":"correct-horse"}`: "This email already belongs to an account in the app.",
		`{"email":"ops@example.test","name":"Ops","phone":"+639170000009","password":"correct-horse"}`:   "This phone number already belongs to an account in the app.",
	} {
		writer := postSetup(mux, testSetupToken, body)
		if writer.Code != http.StatusConflict || !strings.Contains(writer.Body.String(), want) {
			t.Fatalf("body %s answered %d %s", body, writer.Code, writer.Body.String())
		}
	}
}
