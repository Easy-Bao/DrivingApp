package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	adminhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/transport/http"
)

const testToken = "create-admin-test-token-0123456789abcdef"

type fakeConsole struct {
	terminal bool
	secrets  []string
}

func (console *fakeConsole) IsTerminal() bool { return console.terminal }

func (console *fakeConsole) ReadSecret() (string, error) {
	if len(console.secrets) == 0 {
		return "", errors.New("no more secrets")
	}
	secret := console.secrets[0]
	console.secrets = console.secrets[1:]
	return secret, nil
}

type setupAPI struct {
	*httptest.Server
	bodies     []map[string]string
	tokens     []string
	statusCode int
	statusBody string
}

func newSetupAPI(t *testing.T, status int, reply string) *setupAPI {
	t.Helper()
	api := &setupAPI{statusCode: http.StatusNoContent}
	api.Server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/api/v1/admin/setup" {
			http.NotFound(w, r)
			return
		}
		if r.Method == http.MethodGet {
			api.tokens = append(api.tokens, r.Header.Get(adminhttp.AdminSetupTokenHeader))
			w.WriteHeader(api.statusCode)
			_, _ = w.Write([]byte(api.statusBody))
			return
		}
		var body map[string]string
		if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
			t.Errorf("decode request: %v", err)
		}
		api.bodies = append(api.bodies, body)
		api.tokens = append(api.tokens, r.Header.Get(adminhttp.AdminSetupTokenHeader))
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(status)
		_, _ = w.Write([]byte(reply))
	}))
	t.Cleanup(api.Close)
	return api
}

func environment(values map[string]string) func(string) string {
	return func(key string) string { return values[key] }
}

func TestRunAsksForEachDetailAndCreatesTheAdmin(t *testing.T) {
	api := newSetupAPI(t, http.StatusCreated, `{"id":41,"email":"ops@example.test","name":"Ops Admin"}`)
	console := &fakeConsole{terminal: true, secrets: []string{"short", "correct-horse", "different", "correct-horse", "correct-horse"}}
	input := strings.NewReader("not-an-email\nOps@Example.TEST\nOps Admin\n12345\n0917 123 4567\ny\n")
	var output strings.Builder

	err := run(context.Background(), []string{"-url", api.URL}, environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}), input, &output, console, api.Client())
	if err != nil {
		t.Fatalf("run() error = %v\n%s", err, output.String())
	}
	want := map[string]string{"email": "ops@example.test", "name": "Ops Admin", "phone": "+639171234567", "password": "correct-horse"}
	if len(api.bodies) != 1 || !equalMaps(api.bodies[0], want) {
		t.Fatalf("sent %v, want %v", api.bodies, want)
	}
	if len(api.tokens) != 2 || api.tokens[0] != testToken || api.tokens[1] != testToken {
		t.Fatalf("the setup token header must go with the check and the request, got %d", len(api.tokens))
	}
	text := output.String()
	for _, expected := range []string{
		"Enter a valid email address.",
		"Enter a mobile number such as 09171234567 or +639171234567.",
		"Use a password of 8 to 72 characters.",
		"The passwords do not match. Try again.",
		"Phone  +639171234567",
		"Created admin account 41 for ops@example.test.",
	} {
		if !strings.Contains(text, expected) {
			t.Fatalf("output is missing %q:\n%s", expected, text)
		}
	}
	if strings.Contains(text, "correct-horse") {
		t.Fatal("the password must never be printed")
	}
}

func TestRunCreatesNothingWhenNotConfirmed(t *testing.T) {
	api := newSetupAPI(t, http.StatusCreated, `{"id":41}`)
	console := &fakeConsole{terminal: true, secrets: []string{"correct-horse", "correct-horse"}}
	input := strings.NewReader("ops@example.test\nOps\n+639171234567\nn\n")
	var output strings.Builder

	err := run(context.Background(), []string{"-url", api.URL}, environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}), input, &output, console, api.Client())
	if !errors.Is(err, errCancelled) || len(api.bodies) != 0 {
		t.Fatalf("run() error = %v, sent %d requests", err, len(api.bodies))
	}
}

func TestRunReadsFlagsAndPasswordWithoutATerminal(t *testing.T) {
	api := newSetupAPI(t, http.StatusCreated, `{"id":7,"email":"ops@example.test","name":"Ops"}`)
	var output strings.Builder
	err := run(context.Background(),
		[]string{"-url", api.URL, "-email", "ops@example.test", "-name", "Ops", "-phone", "09171234567", "-password-stdin"},
		environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}),
		strings.NewReader("correct-horse\n"), &output, &fakeConsole{}, api.Client())
	if err != nil {
		t.Fatalf("run() error = %v", err)
	}
	if api.bodies[0]["phone"] != "+639171234567" || api.bodies[0]["password"] != "correct-horse" {
		t.Fatalf("sent %v", api.bodies[0])
	}

	err = run(context.Background(), []string{"-url", api.URL}, environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}), strings.NewReader(""), &output, &fakeConsole{}, api.Client())
	if err == nil || !strings.Contains(err.Error(), "-password-stdin") {
		t.Fatalf("run() without a terminal error = %v", err)
	}
}

func TestRunExplainsSetupProblems(t *testing.T) {
	flags := func(url string) []string {
		return []string{"-url", url, "-email", "ops@example.test", "-name", "Ops", "-phone", "+639171234567", "-password-stdin"}
	}
	runWith := func(url string, env map[string]string, client *http.Client) error {
		var output strings.Builder
		return run(context.Background(), flags(url), environment(env), strings.NewReader("correct-horse\n"), &output, &fakeConsole{}, client)
	}
	withToken := map[string]string{"ADMIN_SETUP_TOKEN": testToken}

	if err := runWith("http://127.0.0.1:1", map[string]string{}, http.DefaultClient); err == nil || !strings.Contains(err.Error(), "ADMIN_SETUP_TOKEN must be set") {
		t.Fatalf("missing token error = %v", err)
	}

	conflict := newSetupAPI(t, http.StatusConflict, `{"message":"An admin account already exists. Sign in to the console instead."}`)
	if err := runWith(conflict.URL, withToken, conflict.Client()); err == nil || err.Error() != "An admin account already exists. Sign in to the console instead." {
		t.Fatalf("conflict error = %v", err)
	}

	missing := httptest.NewServer(http.NotFoundHandler())
	defer missing.Close()
	if err := runWith(missing.URL, withToken, missing.Client()); err == nil || !strings.Contains(err.Error(), "started without ADMIN_SETUP_TOKEN") {
		t.Fatalf("missing endpoint error = %v", err)
	}

	stopped := httptest.NewServer(http.NotFoundHandler())
	stoppedURL := stopped.URL
	stopped.Close()
	if err := runWith(stoppedURL, withToken, http.DefaultClient); err == nil || !strings.Contains(err.Error(), "cannot reach the API") {
		t.Fatalf("stopped API error = %v", err)
	}
}

func TestRunRefusesRedirectsWithoutLeakingSetupToken(t *testing.T) {
	targetCalled := false
	target := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		targetCalled = true
		if r.Header.Get(adminhttp.AdminSetupTokenHeader) != "" {
			t.Errorf("setup token leaked to redirect target")
		}
		w.WriteHeader(http.StatusNoContent)
	}))
	defer target.Close()

	redirector := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		http.Redirect(w, r, target.URL+"/api/v1/admin/setup", http.StatusFound)
	}))
	defer redirector.Close()

	var output strings.Builder
	err := run(
		t.Context(),
		[]string{"-url", redirector.URL, "-email", "ops@example.test", "-name", "Ops", "-phone", "+639171234567", "-password-stdin"},
		environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}),
		strings.NewReader("correct-horse\n"),
		&output,
		&fakeConsole{},
		redirector.Client(),
	)
	if err == nil || !strings.Contains(err.Error(), "redirect status 302") {
		t.Fatalf("redirect error = %v, want redirect refusal", err)
	}
	if targetCalled {
		t.Fatal("setup client followed redirect")
	}
}

func TestRunReturnsContextCanceledError(t *testing.T) {
	ctx, cancel := context.WithCancel(t.Context())
	cancel()
	api := newSetupAPI(t, http.StatusCreated, `{"id":41}`)
	var output strings.Builder
	err := run(
		ctx,
		[]string{"-url", api.URL, "-email", "ops@example.test", "-name", "Ops", "-phone", "+639171234567", "-password-stdin"},
		environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}),
		strings.NewReader("correct-horse\n"),
		&output,
		&fakeConsole{},
		api.Client(),
	)
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("canceled run() error = %v, want context.Canceled", err)
	}
}

func TestRunStopsBeforeAskingWhenSetupIsNotOpen(t *testing.T) {
	for name, test := range map[string]struct {
		status int
		body   string
		want   string
	}{
		"admin exists":    {http.StatusConflict, `{"message":"An admin account already exists. Sign in to the console instead."}`, "An admin account already exists."},
		"different token": {http.StatusForbidden, `{"message":"The admin setup token is missing or wrong."}`, "different ADMIN_SETUP_TOKEN"},
	} {
		api := newSetupAPI(t, http.StatusCreated, `{"id":41}`)
		api.statusCode, api.statusBody = test.status, test.body
		var output strings.Builder
		console := &fakeConsole{terminal: true}
		err := run(context.Background(), []string{"-url", api.URL}, environment(map[string]string{"ADMIN_SETUP_TOKEN": testToken}), strings.NewReader("ops@example.test\n"), &output, console, api.Client())
		if err == nil || !strings.Contains(err.Error(), test.want) {
			t.Fatalf("%s: error = %v", name, err)
		}
		if strings.Contains(output.String(), "Email:") || len(api.bodies) != 0 {
			t.Fatalf("%s: asked for details or sent them:\n%s", name, output.String())
		}
	}
}

func TestParseOptionsRequiresHTTPSForAnotherMachine(t *testing.T) {
	env := environment(map[string]string{})
	for address, ok := range map[string]bool{
		"http://127.0.0.1:8000":    true,
		"http://localhost:8000":    true,
		"http://[::1]:8000":        true,
		"https://api.example.test": true,
		"http://api.example.test":  false,
		"http://10.0.0.5:8000":     false,
		"ftp://api.example.test":   false,
		"not a url":                false,
	} {
		var output strings.Builder
		_, err := parseOptions([]string{"-url", address}, env, &output)
		if (err == nil) != ok {
			t.Fatalf("parseOptions(-url %s) error = %v, want ok %v", address, err, ok)
		}
	}
}

func TestParseOptionsUsesTheAPIPort(t *testing.T) {
	var output strings.Builder
	opts, err := parseOptions(nil, environment(map[string]string{"API_PORT": "9123"}), &output)
	if err != nil || opts.url != "http://127.0.0.1:9123" {
		t.Fatalf("parseOptions() = %+v, %v", opts, err)
	}
}

func equalMaps(got, want map[string]string) bool {
	if len(got) != len(want) {
		return false
	}
	for key, value := range want {
		if got[key] != value {
			return false
		}
	}
	return true
}
