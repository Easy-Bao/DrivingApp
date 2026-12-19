package app

import (
	"encoding/base64"
	"errors"
	"fmt"
	"os"
	"strings"
)

const _maxFirebaseCredentialsBytes = 64 << 10

type PushConfig struct {
	FirebaseCredentials []byte
}

func (config PushConfig) Enabled() bool {
	return len(config.FirebaseCredentials) > 0
}

func loadPushConfig(getenv environmentReader) (PushConfig, error) {
	path := strings.TrimSpace(getenv("FIREBASE_CREDENTIALS_FILE"))
	encoded := strings.TrimSpace(getenv("FIREBASE_CREDENTIALS_BASE64"))
	switch {
	case path != "" && encoded != "":
		return PushConfig{}, errors.New("set only one of FIREBASE_CREDENTIALS_FILE and FIREBASE_CREDENTIALS_BASE64")
	case path != "":
		info, err := os.Stat(path)
		if err != nil {
			return PushConfig{}, fmt.Errorf("read FIREBASE_CREDENTIALS_FILE: %w", err)
		}
		if !info.Mode().IsRegular() || info.Size() > _maxFirebaseCredentialsBytes {
			return PushConfig{}, errors.New("FIREBASE_CREDENTIALS_FILE must be a service account JSON file")
		}
		credentials, err := os.ReadFile(path)
		if err != nil {
			return PushConfig{}, fmt.Errorf("read FIREBASE_CREDENTIALS_FILE: %w", err)
		}
		return PushConfig{FirebaseCredentials: credentials}, nil
	case encoded != "":
		credentials, err := base64.StdEncoding.DecodeString(encoded)
		if err != nil || len(credentials) > _maxFirebaseCredentialsBytes {
			return PushConfig{}, errors.New("FIREBASE_CREDENTIALS_BASE64 must be a base64 encoded service account JSON file")
		}
		return PushConfig{FirebaseCredentials: credentials}, nil
	default:
		return PushConfig{}, nil
	}
}
