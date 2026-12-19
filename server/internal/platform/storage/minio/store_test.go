package minio

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"net/http"
	"net/http/httptest"
	"strconv"
	"strings"
	"testing"
	"time"

	miniosdk "github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
)

func TestNewObjectStoreRejectsNilPool(t *testing.T) {
	if _, err := NewObjectStore(nil, nil, Config{}); err == nil {
		t.Fatal("NewObjectStore() accepted a nil PostgreSQL pool")
	}
}

func TestNewMinIOObjectKeyPassesStorageKeyValidation(t *testing.T) {
	key, err := newMinIOObjectKey()
	if err != nil {
		t.Fatalf("newMinIOObjectKey() error = %v", err)
	}
	if err := validateStorageObjectKey(key); err != nil {
		t.Fatalf("validateStorageObjectKey(%q) error = %v", key, err)
	}
}

func TestStorageKeyValidationAcceptsPostgreSQLKeysAndRejectsOtherKeys(t *testing.T) {
	for _, key := range []string{
		"db/v1/0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
		"minio/v1/0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
	} {
		if err := validateStorageObjectKey(key); err != nil {
			t.Fatalf("validateStorageObjectKey(%q) error = %v", key, err)
		}
	}
	validHex := "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
	for _, key := range []string{
		"unknown/v1/0123456789abcdef",
		"minio/v1/../object",
		"minio/v1/../" + validHex,
		"minio/v1/nested/" + validHex,
		"db/v1/../" + validHex,
		"minio/v1/ABCDEF",
	} {
		if err := validateStorageObjectKey(key); err == nil {
			t.Errorf("validateStorageObjectKey(%q) accepted an invalid key", key)
		}
	}
}

func TestValidateContentEnforcesSizeChecksumAndDetectedType(t *testing.T) {
	content := []byte("private document content")
	checksum := sha256.Sum256(content)
	checksumText := hex.EncodeToString(checksum[:])
	contentType := "text/plain; charset=utf-8"

	if _, err := validateContent(content, contentType, int64(len(content)), checksumText, 1024); err != nil {
		t.Fatalf("validateContent() error = %v", err)
	}
	for name, values := range map[string]struct {
		content     []byte
		contentType string
		sizeBytes   int64
		checksum    string
	}{
		"too large": {
			content: content, contentType: contentType, sizeBytes: int64(len(content)), checksum: checksumText,
		},
		"bad size": {
			content: content, contentType: contentType, sizeBytes: int64(len(content) + 1), checksum: checksumText,
		},
		"bad checksum": {
			content: content, contentType: contentType, sizeBytes: int64(len(content)), checksum: "wrong",
		},
		"bad content type": {
			content: content, contentType: "image/png", sizeBytes: int64(len(content)), checksum: checksumText,
		},
	} {
		t.Run(name, func(t *testing.T) {
			maxBytes := int64(1024)
			if name == "too large" {
				maxBytes = int64(len(content) - 1)
			}
			if _, err := validateContent(values.content, values.contentType, values.sizeBytes, values.checksum, maxBytes); err == nil {
				t.Fatal("validateContent() accepted invalid content")
			}
		})
	}
}

func TestReadMinIOFetchesTheObjectInOneRequestAndChecksItsLength(t *testing.T) {
	var methods []string
	body := []byte("stored object")
	server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		methods = append(methods, request.Method)
		writer.Header().Set("Content-Length", strconv.Itoa(len(body)))
		writer.Header().Set("Last-Modified", time.Now().UTC().Format(http.TimeFormat))
		writer.Header().Set("ETag", `"etag"`)
		_, _ = writer.Write(body)
	}))
	t.Cleanup(server.Close)
	transport, err := objectStoreTransport(false)
	if err != nil {
		t.Fatal(err)
	}
	client, err := miniosdk.New(strings.TrimPrefix(server.URL, "http://"), &miniosdk.Options{
		Creds:     credentials.NewStaticV4("access", "secret", ""),
		Region:    "us-east-1",
		Transport: transport,
	})
	if err != nil {
		t.Fatal(err)
	}
	store := &ObjectStore{client: client, config: Config{Bucket: "private"}}

	content, err := store.readMinIO(context.Background(), "minio/v1/key", int64(len(body)))
	if err != nil || string(content) != string(body) {
		t.Fatalf("readMinIO() = %q, %v", content, err)
	}
	if len(methods) != 1 || methods[0] != http.MethodGet {
		t.Fatalf("requests = %v, want a single GET", methods)
	}
	for _, expected := range []int64{int64(len(body)) - 1, int64(len(body)) + 1} {
		if _, err := store.readMinIO(context.Background(), "minio/v1/key", expected); err == nil {
			t.Fatalf("readMinIO() with recorded size %d accepted a %d byte object", expected, len(body))
		}
	}
}

func TestObjectStoreTransportBoundsConnectionWaits(t *testing.T) {
	transport, err := objectStoreTransport(true)
	if err != nil {
		t.Fatal(err)
	}
	if transport.ResponseHeaderTimeout <= 0 || transport.ResponseHeaderTimeout > 10*time.Second {
		t.Fatalf("response header timeout = %v", transport.ResponseHeaderTimeout)
	}
	if transport.TLSHandshakeTimeout <= 0 || transport.TLSHandshakeTimeout > 5*time.Second {
		t.Fatalf("TLS handshake timeout = %v", transport.TLSHandshakeTimeout)
	}
	if transport.TLSClientConfig == nil || !transport.DisableCompression {
		t.Fatal("transport lost the SDK defaults for TLS and compression")
	}
}
