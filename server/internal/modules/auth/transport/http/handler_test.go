package http

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

func TestLoginRoutesShareTheAccountAttemptBudget(t *testing.T) {
	router := chi.NewRouter()
	NewRouter(RouterDependencies{
		RouteSecurity: middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
			RateLimiter: middleware.NewRateLimiter(middleware.RateLimiterDependencies{
				Store:  middleware.NewMemoryCounterStore(),
				Config: middleware.RateLimitConfig{Authentication: 2, Window: 365 * 24 * time.Hour},
			}),
		}),
	}).RegisterRoutes(router)
	tests := []struct {
		path   string
		email  string
		remote string
		status int
	}{
		{"login", "passenger@example.test", "192.0.2.1:1000", http.StatusUnauthorized},
		{"passenger/login", " Passenger@Example.Test ", "192.0.2.2:1000", http.StatusUnauthorized},
		{"driver/login", "passenger@example.test", "192.0.2.3:1000", http.StatusTooManyRequests},
		{"login", "another@example.test", "192.0.2.3:1000", http.StatusUnauthorized},
	}
	for _, test := range tests {
		body := strings.NewReader(`{"email":"` + test.email + `","password":"invalid-test-password"}`)
		request := httptest.NewRequest(http.MethodPost, "/api/v1/auth/"+test.path, body)
		request.RemoteAddr = test.remote
		request.Header.Set("Content-Type", "application/json")
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, request)
		if recorder.Code != test.status {
			t.Fatalf("%s: status = %d, want %d", test.path, recorder.Code, test.status)
		}
		if test.status == http.StatusTooManyRequests && recorder.Header().Get("Retry-After") == "" {
			t.Fatal("throttle response missing Retry-After")
		}
	}
}

func TestAuthSessionResponseVerificationState(t *testing.T) {
	account := domain.User{ID: 7, Email: "passenger@example.com", Role: domain.Passenger}

	tests := []struct {
		name     string
		verified bool
		wantKey  bool
	}{
		{name: "verified session", verified: true, wantKey: true},
		{name: "unverified session", verified: false, wantKey: false},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			payload := authSessionResponse(
				account,
				authapp.SessionTokens{AccessToken: "access", RefreshToken: "refresh"},
				!test.verified,
				test.verified,
			)
			encoded, err := json.Marshal(payload)
			if err != nil {
				t.Fatalf("marshal session response: %v", err)
			}

			var body struct {
				Data struct {
					Verified bool `json:"verified"`
				} `json:"data"`
			}
			if err := json.Unmarshal(encoded, &body); err != nil {
				t.Fatalf("unmarshal session response: %v", err)
			}
			if body.Data.Verified != test.verified {
				t.Fatalf("verified = %t, want %t", body.Data.Verified, test.verified)
			}

			var raw map[string]any
			if err := json.Unmarshal(encoded, &raw); err != nil {
				t.Fatalf("unmarshal raw session response: %v", err)
			}
			data, ok := raw["data"].(map[string]any)
			if !ok {
				t.Fatal("session response data is not an object")
			}
			_, hasVerifiedKey := data["verified"]
			if hasVerifiedKey != test.wantKey {
				t.Fatalf("verified key present = %t, want %t", hasVerifiedKey, test.wantKey)
			}
		})
	}
}

func TestAuthSessionResponseKeepsAccountFieldsAtTheHTTPBoundary(t *testing.T) {
	payload := authSessionResponse(
		domain.User{
			ID:           7,
			Email:        "driver@example.com",
			Phone:        "+639171234567",
			Name:         "Ada Driver",
			Role:         domain.Driver,
			PasswordHash: "must-not-leak",
			IsVerified:   true,
			VehicleType:  "Motorcycle",
			PlateNumber:  "ABC123",
		},
		authapp.SessionTokens{AccessToken: "access", RefreshToken: "refresh"},
		false,
		true,
	)
	encoded, err := json.Marshal(payload)
	if err != nil {
		t.Fatalf("marshal session response: %v", err)
	}

	var body map[string]any
	if err := json.Unmarshal(encoded, &body); err != nil {
		t.Fatalf("unmarshal session response: %v", err)
	}
	data, ok := body["data"].(map[string]any)
	if !ok {
		t.Fatal("session response data is not an object")
	}
	user, ok := data["user"].(map[string]any)
	if !ok {
		t.Fatal("session response user is not an object")
	}
	if user["isVerified"] != true || user["vehicleType"] != "Motorcycle" ||
		user["plateNumber"] != "ABC123" {
		t.Fatalf("unexpected account response fields: %#v", user)
	}
	for _, field := range []string{"PasswordHash", "password_hash", "passwordHash"} {
		if _, exists := user[field]; exists {
			t.Fatalf("account response leaked %q: %#v", field, user)
		}
	}
}

func TestOTPMaxAttemptsReturnTooManyRequests(t *testing.T) {
	if status := otpErrorStatus(domain.ErrOTPMaxAttemptsExceeded); status != http.StatusTooManyRequests {
		t.Fatalf("status = %d, want %d", status, http.StatusTooManyRequests)
	}
	if message := safeAuthError(domain.ErrOTPMaxAttemptsExceeded); message == "" {
		t.Fatal("expected an informative OTP lockout message")
	}
}

func TestCodeRequestedTooSoonAsksTheClientToWait(t *testing.T) {
	recorder := httptest.NewRecorder()
	writeOTPError(recorder, domain.ErrOTPRequestTooSoon)

	if recorder.Code != http.StatusTooManyRequests {
		t.Fatalf("status = %d, want %d", recorder.Code, http.StatusTooManyRequests)
	}
	if got := recorder.Header().Get("Retry-After"); got != "60" {
		t.Fatalf("Retry-After = %q, want 60", got)
	}
	if status := registrationErrorStatus(domain.ErrOTPRequestTooSoon); status != http.StatusTooManyRequests {
		t.Fatalf("registrationErrorStatus = %d, want %d", status, http.StatusTooManyRequests)
	}
}

func TestAuthHTTPStatusMappingsForValidationAndSuspension(t *testing.T) {
	if status := registrationErrorStatus(domain.ErrInvalidCredentials); status != http.StatusBadRequest {
		t.Fatalf("registrationErrorStatus(ErrInvalidCredentials) = %d, want %d", status, http.StatusBadRequest)
	}
	if status := otpErrorStatus(domain.ErrInvalidCredentials); status != http.StatusBadRequest {
		t.Fatalf("otpErrorStatus(ErrInvalidCredentials) = %d, want %d", status, http.StatusBadRequest)
	}
	if status := otpErrorStatus(domain.ErrRefreshSessionUnavailable); status != http.StatusServiceUnavailable {
		t.Fatalf("otpErrorStatus(ErrRefreshSessionUnavailable) = %d, want %d", status, http.StatusServiceUnavailable)
	}
	if status := otpErrorStatus(domain.ErrEmailTaken); status != http.StatusConflict {
		t.Fatalf("otpErrorStatus(ErrEmailTaken) = %d, want %d", status, http.StatusConflict)
	}
	if status := otpErrorStatus(domain.ErrAccountConflict); status != http.StatusConflict {
		t.Fatalf("otpErrorStatus(ErrAccountConflict) = %d, want %d", status, http.StatusConflict)
	}
}

func TestWrongCurrentPasswordDoesNotLookLikeAnExpiredSession(t *testing.T) {
	cases := map[error]int{
		domain.ErrCurrentPasswordIncorrect: http.StatusUnprocessableEntity,
		domain.ErrWeakPassword:             http.StatusBadRequest,
		domain.ErrPasswordUnchanged:        http.StatusBadRequest,
		domain.ErrPasswordChangeForbidden:  http.StatusForbidden,
		domain.ErrAccountSuspended:         http.StatusForbidden,
	}
	for err, want := range cases {
		recorder := httptest.NewRecorder()
		writeChangePasswordError(recorder, httptest.NewRequest(http.MethodPatch, "/", nil), err)
		if recorder.Code != want {
			t.Fatalf("%v status = %d, want %d", err, recorder.Code, want)
		}
	}
}

func TestChangePasswordRouteRestrictsNonAdmins(t *testing.T) {
	verifier := security.NewTokenManager("a-test-secret-that-is-long-enough-for-hmac-signing")
	router := chi.NewRouter()
	NewRouter(RouterDependencies{Verifier: verifier}).RegisterRoutes(router)
	for _, role := range []string{security.RolePassenger, security.RoleDriver} {
		token, err := verifier.IssueWithRole("42", role)
		if err != nil {
			t.Fatalf("issue token for %s: %v", role, err)
		}
		request := httptest.NewRequest(
			http.MethodPatch,
			"/api/v1/users/me/password",
			strings.NewReader(`{"current_password":"a","new_password":"b"}`),
		)
		request.Header.Set("Authorization", "Bearer "+token)
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, request)
		if recorder.Code != http.StatusForbidden {
			t.Fatalf("role %s status = %d, want 403", role, recorder.Code)
		}
	}
}

func TestChangePasswordRouteRequiresSignIn(t *testing.T) {
	router := chi.NewRouter()
	NewRouter(RouterDependencies{
		Verifier: security.NewTokenManager("a-test-secret-that-is-long-enough-for-hmac-signing"),
	}).RegisterRoutes(router)
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, httptest.NewRequest(
		http.MethodPatch,
		"/api/v1/users/me/password",
		strings.NewReader(`{"current_password":"a","new_password":"b"}`),
	))
	if recorder.Code != http.StatusUnauthorized {
		t.Fatalf("status = %d, want 401", recorder.Code)
	}
}

func TestDeleteAccountRouteIsNotRegistered(t *testing.T) {
	verifier := security.NewTokenManager("a-test-secret-that-is-long-enough-for-hmac-signing")
	router := chi.NewRouter()
	NewRouter(RouterDependencies{Verifier: verifier}).RegisterRoutes(router)
	token, err := verifier.IssueWithRole("42", "passenger")
	if err != nil {
		t.Fatalf("issue token: %v", err)
	}
	request := httptest.NewRequest(
		http.MethodDelete,
		"/api/v1/users/me",
		strings.NewReader(`{"current_password":"a"}`),
	)
	request.Header.Set("Authorization", "Bearer "+token)
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	if recorder.Code != http.StatusNotFound {
		t.Fatalf("status = %d, want 404", recorder.Code)
	}
}

func TestDriverVerificationRoutesAreRegistered(t *testing.T) {
	router := chi.NewRouter()
	NewRouter(RouterDependencies{}).RegisterRoutes(router)
	for _, path := range []string{"driver/otp", "driver/verify-otp"} {
		request := httptest.NewRequest(
			http.MethodPost,
			"/api/v1/auth/"+path,
			strings.NewReader(`{"email":"driver@example.test","code":"123456"}`),
		)
		request.Header.Set("Content-Type", "application/json")
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, request)
		if recorder.Code != http.StatusServiceUnavailable {
			t.Fatalf("%s: status = %d, want %d without a code service", path, recorder.Code, http.StatusServiceUnavailable)
		}
	}
}

func TestDriverRegistrationWaitsForVerificationService(t *testing.T) {
	router := chi.NewRouter()
	NewRouter(RouterDependencies{}).RegisterRoutes(router)
	request := httptest.NewRequest(
		http.MethodPost,
		"/api/v1/auth/register",
		strings.NewReader(`{"email":"driver@example.test","phone":"+639171234568","name":"Driver","password":"secret123","vehicle_type":"Tricycle","plate_number":"ABC-1234","role":"driver"}`),
	)
	request.Header.Set("Content-Type", "application/json")
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	if recorder.Code != http.StatusServiceUnavailable {
		t.Fatalf("driver registration status = %d, want %d without a code service", recorder.Code, http.StatusServiceUnavailable)
	}
}
