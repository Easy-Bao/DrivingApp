package http

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type googleVerifierFake struct {
	err error
}

func (fake googleVerifierFake) Verify(context.Context, string) (domain.GoogleIdentity, error) {
	if fake.err != nil {
		return domain.GoogleIdentity{}, fake.err
	}
	return domain.GoogleIdentity{Subject: "1", Email: "ana@example.com", EmailVerified: true, Name: "Ana"}, nil
}

type googleUsersFake struct {
	authapp.VerifiedUserStore
	existing domain.User
}

func (fake googleUsersFake) FindByEmail(context.Context, string) (domain.User, error) {
	if fake.existing.ID == 0 {
		return domain.User{}, domain.ErrUserNotFound
	}
	return fake.existing, nil
}

type googleSessionsFake struct {
	authapp.SessionStore
}

func (googleSessionsFake) Create(context.Context, domain.RefreshSession) error {
	return nil
}

func serveGoogle(t *testing.T, verifier googleVerifierFake, users googleUsersFake, body string) *httptest.ResponseRecorder {
	t.Helper()
	router := chi.NewRouter()
	NewRouter(RouterDependencies{
		Google: authapp.NewGoogleSignInService(authapp.GoogleSignInDependencies{
			Verifier: verifier,
			Users:    users,
			Tokens:   security.NewTokenManager("google-handler-test-secret"),
			Sessions: googleSessionsFake{},
		}),
	}).RegisterRoutes(router)
	request := httptest.NewRequest(http.MethodPost, "/api/v1/auth/google", strings.NewReader(body))
	request.Header.Set("Content-Type", "application/json")
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	return recorder
}

func TestGoogleSignInReturnsSessionForExistingAccount(t *testing.T) {
	users := googleUsersFake{existing: domain.User{ID: 9, Email: "ana@example.com", Role: domain.Driver}}
	recorder := serveGoogle(t, googleVerifierFake{}, users, `{"id_token":"token","role":"driver"}`)
	if recorder.Code != http.StatusOK {
		t.Fatalf("status = %d body = %s", recorder.Code, recorder.Body.String())
	}
	var body SessionResponse
	if err := json.NewDecoder(recorder.Body).Decode(&body); err != nil {
		t.Fatalf("decode: %v", err)
	}
	if body.Data.User.ID != 9 || body.Data.Token == "" || body.Data.RefreshToken == "" || body.Data.NeedsVerification {
		t.Fatalf("body = %+v", body)
	}
}

func TestGoogleSignInAsksForProfile(t *testing.T) {
	recorder := serveGoogle(t, googleVerifierFake{}, googleUsersFake{}, `{"id_token":"token","role":"passenger"}`)
	if recorder.Code != http.StatusOK || !strings.Contains(recorder.Body.String(), `"needsProfile":true`) ||
		!strings.Contains(recorder.Body.String(), `"email":"ana@example.com"`) {
		t.Fatalf("status = %d body = %s", recorder.Code, recorder.Body.String())
	}
}

func TestGoogleSignInErrorStatuses(t *testing.T) {
	cases := map[string]struct {
		verifier googleVerifierFake
		users    googleUsersFake
		body     string
		status   int
		message  string
	}{
		"bad role":     {body: `{"id_token":"token","role":"admin"}`, status: http.StatusBadRequest},
		"bad token":    {verifier: googleVerifierFake{err: domain.ErrInvalidGoogleToken}, body: `{"id_token":"x","role":"driver"}`, status: http.StatusUnauthorized},
		"not set up":   {verifier: googleVerifierFake{err: domain.ErrGoogleSignInUnavailable}, body: `{"id_token":"x","role":"driver"}`, status: http.StatusServiceUnavailable},
		"bad phone":    {body: `{"id_token":"x","role":"passenger","phone":"123"}`, status: http.StatusBadRequest},
		"unknown json": {body: `{"id_token":"x","role":"passenger","extra":true}`, status: http.StatusBadRequest},
	}
	for name, input := range cases {
		t.Run(name, func(t *testing.T) {
			recorder := serveGoogle(t, input.verifier, input.users, input.body)
			if recorder.Code != input.status || !strings.Contains(recorder.Body.String(), input.message) {
				t.Fatalf("status = %d body = %s", recorder.Code, recorder.Body.String())
			}
		})
	}
}

func TestGoogleSignInNeverRevealsTheRoleOfATakenEmail(t *testing.T) {
	cases := map[string]struct {
		existing domain.Role
		role     string
	}{
		"driver email in the passenger app": {domain.Driver, "passenger"},
		"passenger email in the driver app": {domain.Passenger, "driver"},
		"admin email in the passenger app":  {domain.Admin, "passenger"},
	}
	for name, test := range cases {
		t.Run(name, func(t *testing.T) {
			users := googleUsersFake{existing: domain.User{ID: 3, Role: test.existing}}
			recorder := serveGoogle(t, googleVerifierFake{}, users, `{"id_token":"x","role":"`+test.role+`"}`)
			body := recorder.Body.String()
			if recorder.Code != http.StatusConflict || !strings.Contains(body, "That email is already registered.") {
				t.Fatalf("status = %d body = %s", recorder.Code, body)
			}
			for _, role := range []string{"driver", "passenger", "admin"} {
				if strings.Contains(strings.ToLower(body), role) {
					t.Fatalf("body names the account type %q: %s", role, body)
				}
			}
		})
	}
}
