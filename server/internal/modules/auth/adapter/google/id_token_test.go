package google

import (
	"context"
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"math/big"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

const _audience = "web-client.apps.googleusercontent.com"

var _now = time.Date(2026, 12, 19, 10, 0, 0, 0, time.UTC)

type keyServer struct {
	key      *rsa.PrivateKey
	server   *httptest.Server
	requests atomic.Int32
}

func newKeyServer(t *testing.T) *keyServer {
	t.Helper()
	key, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatalf("generate key: %v", err)
	}
	keys := &keyServer{key: key}
	keys.server = httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		keys.requests.Add(1)
		writer.Header().Set("Cache-Control", "public, max-age=600")
		_ = json.NewEncoder(writer).Encode(map[string]any{"keys": []map[string]string{{
			"kty": "RSA",
			"kid": "key-1",
			"n":   base64.RawURLEncoding.EncodeToString(key.N.Bytes()),
			"e":   base64.RawURLEncoding.EncodeToString(big.NewInt(int64(key.E)).Bytes()),
		}}})
	}))
	t.Cleanup(keys.server.Close)
	return keys
}

func (keys *keyServer) verifier() *Verifier {
	return NewVerifier(
		[]string{_audience},
		WithCertsURL(keys.server.URL),
		WithHTTPClient(keys.server.Client()),
		WithClock(func() time.Time { return _now }),
	)
}

func (keys *keyServer) sign(t *testing.T, kid string, claims map[string]any) string {
	t.Helper()
	header, _ := json.Marshal(map[string]string{"alg": "RS256", "kid": kid, "typ": "JWT"})
	payload, _ := json.Marshal(claims)
	signingInput := base64.RawURLEncoding.EncodeToString(header) + "." + base64.RawURLEncoding.EncodeToString(payload)
	digest := sha256.Sum256([]byte(signingInput))
	signature, err := rsa.SignPKCS1v15(rand.Reader, keys.key, crypto.SHA256, digest[:])
	if err != nil {
		t.Fatalf("sign: %v", err)
	}
	return signingInput + "." + base64.RawURLEncoding.EncodeToString(signature)
}

func validClaims() map[string]any {
	return map[string]any{
		"iss":            "https://accounts.google.com",
		"aud":            _audience,
		"sub":            "1234567890",
		"email":          "ana@example.com",
		"email_verified": true,
		"name":           " Ana Cruz ",
		"iat":            _now.Add(-time.Minute).Unix(),
		"exp":            _now.Add(time.Hour).Unix(),
	}
}

func TestVerifyAcceptsGoogleSignedToken(t *testing.T) {
	keys := newKeyServer(t)
	verifier := keys.verifier()
	identity, err := verifier.Verify(context.Background(), keys.sign(t, "key-1", validClaims()))
	if err != nil {
		t.Fatalf("Verify() error = %v", err)
	}
	if identity.Email != "ana@example.com" || !identity.EmailVerified || identity.Name != "Ana Cruz" || identity.Subject != "1234567890" {
		t.Fatalf("identity = %+v", identity)
	}
	if _, err := verifier.Verify(context.Background(), keys.sign(t, "key-1", validClaims())); err != nil {
		t.Fatalf("second Verify() error = %v", err)
	}
	if keys.requests.Load() != 1 {
		t.Fatalf("certificate requests = %d, want cached keys", keys.requests.Load())
	}
}

func TestVerifyRejectsBadTokens(t *testing.T) {
	keys := newKeyServer(t)
	other, _ := rsa.GenerateKey(rand.Reader, 2048)
	forged := &keyServer{key: other}
	mutate := func(change func(map[string]any)) map[string]any {
		claims := validClaims()
		change(claims)
		return claims
	}
	cases := map[string]string{
		"wrong audience": keys.sign(t, "key-1", mutate(func(c map[string]any) { c["aud"] = "someone-else" })),
		"wrong issuer":   keys.sign(t, "key-1", mutate(func(c map[string]any) { c["iss"] = "https://evil.example" })),
		"expired":        keys.sign(t, "key-1", mutate(func(c map[string]any) { c["exp"] = _now.Add(-time.Hour).Unix() })),
		"no email":       keys.sign(t, "key-1", mutate(func(c map[string]any) { delete(c, "email") })),
		"unknown key":    keys.sign(t, "key-2", validClaims()),
		"forged":         forged.sign(t, "key-1", validClaims()),
		"malformed":      "not-a-token",
		"too long":       strings.Repeat("a", _maxTokenBytes+1),
	}
	for name, token := range cases {
		t.Run(name, func(t *testing.T) {
			if _, err := keys.verifier().Verify(context.Background(), token); !errors.Is(err, domain.ErrInvalidGoogleToken) {
				t.Fatalf("Verify() error = %v", err)
			}
		})
	}
}

func TestVerifyReadsStringEmailVerified(t *testing.T) {
	keys := newKeyServer(t)
	claims := validClaims()
	claims["email_verified"] = "true"
	identity, err := keys.verifier().Verify(context.Background(), keys.sign(t, "key-1", claims))
	if err != nil || !identity.EmailVerified {
		t.Fatalf("Verify() = %+v, %v", identity, err)
	}
}

func TestVerifyWithoutAudiencesIsUnavailable(t *testing.T) {
	if _, err := NewVerifier(nil).Verify(context.Background(), "a.b.c"); !errors.Is(err, domain.ErrGoogleSignInUnavailable) {
		t.Fatalf("Verify() error = %v", err)
	}
}

func TestCacheMaxAge(t *testing.T) {
	if got := cacheMaxAge("public, max-age=19000, must-revalidate"); got != 19000*time.Second {
		t.Fatalf("cacheMaxAge() = %v", got)
	}
	if got := cacheMaxAge(""); got != _defaultKeysMaxAge {
		t.Fatalf("cacheMaxAge() = %v", got)
	}
}
