package app

import (
	"encoding/base64"
	"os"
	"path/filepath"
	"testing"
)

func pushEnvironment(values map[string]string) environmentReader {
	return func(key string) string { return values[key] }
}

func TestLoadPushConfigIsDisabledWithoutCredentials(t *testing.T) {
	config, err := loadPushConfig(pushEnvironment(nil))
	if err != nil || config.Enabled() {
		t.Fatalf("loadPushConfig() = %+v, %v", config, err)
	}
}

func TestLoadPushConfigReadsCredentialsFile(t *testing.T) {
	path := filepath.Join(t.TempDir(), "service-account.json")
	if err := os.WriteFile(path, []byte(`{"type":"service_account"}`), 0o600); err != nil {
		t.Fatalf("write credentials: %v", err)
	}
	config, err := loadPushConfig(pushEnvironment(map[string]string{"FIREBASE_CREDENTIALS_FILE": path}))
	if err != nil || string(config.FirebaseCredentials) != `{"type":"service_account"}` {
		t.Fatalf("loadPushConfig() = %q, %v", config.FirebaseCredentials, err)
	}
}

func TestLoadPushConfigDecodesBase64Credentials(t *testing.T) {
	encoded := base64.StdEncoding.EncodeToString([]byte(`{"type":"service_account"}`))
	config, err := loadPushConfig(pushEnvironment(map[string]string{"FIREBASE_CREDENTIALS_BASE64": encoded}))
	if err != nil || !config.Enabled() {
		t.Fatalf("loadPushConfig() = %+v, %v", config, err)
	}
}

func TestLoadPushConfigRejectsInvalidSettings(t *testing.T) {
	cases := map[string]map[string]string{
		"both":         {"FIREBASE_CREDENTIALS_FILE": "a.json", "FIREBASE_CREDENTIALS_BASE64": "e30="},
		"missing file": {"FIREBASE_CREDENTIALS_FILE": filepath.Join(t.TempDir(), "missing.json")},
		"directory":    {"FIREBASE_CREDENTIALS_FILE": t.TempDir()},
		"bad base64":   {"FIREBASE_CREDENTIALS_BASE64": "not base64!"},
	}
	for name, values := range cases {
		t.Run(name, func(t *testing.T) {
			if _, err := loadPushConfig(pushEnvironment(values)); err == nil {
				t.Fatal("loadPushConfig() error = nil")
			}
		})
	}
}
