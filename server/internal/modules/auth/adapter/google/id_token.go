package google

import (
	"context"
	"crypto"
	"crypto/rsa"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math/big"
	"net/http"
	"slices"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

const (
	_defaultCertsURL   = "https://www.googleapis.com/oauth2/v3/certs"
	_defaultKeysMaxAge = time.Hour
	_minRefreshGap     = time.Minute
	_clockLeeway       = 5 * time.Minute
	_maxTokenBytes     = 8 << 10
	_maxCertsBytes     = 64 << 10
	_requestTimeout    = 10 * time.Second
)

var _issuers = []string{"accounts.google.com", "https://accounts.google.com"}

type Verifier struct {
	client    *http.Client
	certsURL  string
	audiences []string
	now       func() time.Time

	mu          sync.Mutex
	keys        map[string]*rsa.PublicKey
	keysExpire  time.Time
	lastRefresh time.Time
}

type Option func(*Verifier)

func WithCertsURL(url string) Option {
	return func(verifier *Verifier) {
		if url != "" {
			verifier.certsURL = url
		}
	}
}

func WithHTTPClient(client *http.Client) Option {
	return func(verifier *Verifier) {
		if client != nil {
			verifier.client = client
		}
	}
}

func WithClock(now func() time.Time) Option {
	return func(verifier *Verifier) {
		if now != nil {
			verifier.now = now
		}
	}
}

func NewVerifier(audiences []string, options ...Option) *Verifier {
	verifier := &Verifier{
		client:    &http.Client{Timeout: _requestTimeout},
		certsURL:  _defaultCertsURL,
		audiences: slices.Clone(audiences),
		now:       time.Now,
	}
	for _, option := range options {
		if option != nil {
			option(verifier)
		}
	}
	return verifier
}

type tokenHeader struct {
	Algorithm string `json:"alg"`
	KeyID     string `json:"kid"`
}

type tokenClaims struct {
	Issuer        string          `json:"iss"`
	Audience      string          `json:"aud"`
	Subject       string          `json:"sub"`
	Email         string          `json:"email"`
	EmailVerified json.RawMessage `json:"email_verified"`
	Name          string          `json:"name"`
	ExpiresAt     int64           `json:"exp"`
	IssuedAt      int64           `json:"iat"`
}

func (verifier *Verifier) Verify(ctx context.Context, rawToken string) (domain.GoogleIdentity, error) {
	if verifier == nil || len(verifier.audiences) == 0 {
		return domain.GoogleIdentity{}, domain.ErrGoogleSignInUnavailable
	}
	rawToken = strings.TrimSpace(rawToken)
	parts := strings.Split(rawToken, ".")
	if len(rawToken) > _maxTokenBytes || len(parts) != 3 {
		return domain.GoogleIdentity{}, domain.ErrInvalidGoogleToken
	}
	var header tokenHeader
	if decodeSegment(parts[0], &header) != nil || header.Algorithm != "RS256" || header.KeyID == "" {
		return domain.GoogleIdentity{}, domain.ErrInvalidGoogleToken
	}
	signature, err := base64.RawURLEncoding.DecodeString(parts[2])
	if err != nil {
		return domain.GoogleIdentity{}, domain.ErrInvalidGoogleToken
	}
	key, err := verifier.key(ctx, header.KeyID)
	if err != nil {
		return domain.GoogleIdentity{}, err
	}
	digest := sha256.Sum256([]byte(parts[0] + "." + parts[1]))
	if rsa.VerifyPKCS1v15(key, crypto.SHA256, digest[:], signature) != nil {
		return domain.GoogleIdentity{}, domain.ErrInvalidGoogleToken
	}
	var claims tokenClaims
	if decodeSegment(parts[1], &claims) != nil {
		return domain.GoogleIdentity{}, domain.ErrInvalidGoogleToken
	}
	now := verifier.now()
	expired := now.After(time.Unix(claims.ExpiresAt, 0).Add(_clockLeeway))
	issuedInFuture := time.Unix(claims.IssuedAt, 0).After(now.Add(_clockLeeway))
	if !slices.Contains(_issuers, claims.Issuer) || !slices.Contains(verifier.audiences, claims.Audience) ||
		claims.ExpiresAt == 0 || expired || issuedInFuture || claims.Subject == "" || claims.Email == "" {
		return domain.GoogleIdentity{}, domain.ErrInvalidGoogleToken
	}
	return domain.GoogleIdentity{
		Subject:       claims.Subject,
		Email:         claims.Email,
		EmailVerified: parseVerified(claims.EmailVerified),
		Name:          strings.TrimSpace(claims.Name),
	}, nil
}

func (verifier *Verifier) key(ctx context.Context, keyID string) (*rsa.PublicKey, error) {
	verifier.mu.Lock()
	defer verifier.mu.Unlock()
	now := verifier.now()
	key, known := verifier.keys[keyID]
	fresh := now.Before(verifier.keysExpire)
	if known && fresh {
		return key, nil
	}
	if fresh && now.Sub(verifier.lastRefresh) < _minRefreshGap {
		return nil, domain.ErrInvalidGoogleToken
	}
	if err := verifier.refresh(ctx, now); err != nil {
		if known {
			return key, nil
		}
		return nil, err
	}
	if key, known = verifier.keys[keyID]; known {
		return key, nil
	}
	return nil, domain.ErrInvalidGoogleToken
}

type jsonWebKeySet struct {
	Keys []struct {
		KeyType  string `json:"kty"`
		KeyID    string `json:"kid"`
		Modulus  string `json:"n"`
		Exponent string `json:"e"`
	} `json:"keys"`
}

func (verifier *Verifier) refresh(ctx context.Context, now time.Time) error {
	verifier.lastRefresh = now
	request, err := http.NewRequestWithContext(ctx, http.MethodGet, verifier.certsURL, nil)
	if err != nil {
		return fmt.Errorf("%w: build certificate request: %w", domain.ErrGoogleSignInUnavailable, err)
	}
	response, err := verifier.client.Do(request)
	if err != nil {
		return fmt.Errorf("%w: fetch certificates: %w", domain.ErrGoogleSignInUnavailable, err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return fmt.Errorf("%w: certificates returned %d", domain.ErrGoogleSignInUnavailable, response.StatusCode)
	}
	var set jsonWebKeySet
	if err := json.NewDecoder(io.LimitReader(response.Body, _maxCertsBytes)).Decode(&set); err != nil {
		return fmt.Errorf("%w: decode certificates: %w", domain.ErrGoogleSignInUnavailable, err)
	}
	keys := make(map[string]*rsa.PublicKey, len(set.Keys))
	for _, item := range set.Keys {
		if item.KeyType != "RSA" || item.KeyID == "" {
			continue
		}
		modulus, modulusErr := base64.RawURLEncoding.DecodeString(item.Modulus)
		exponent, exponentErr := base64.RawURLEncoding.DecodeString(item.Exponent)
		if modulusErr != nil || exponentErr != nil || len(exponent) == 0 || len(exponent) > 4 {
			continue
		}
		keys[item.KeyID] = &rsa.PublicKey{
			N: new(big.Int).SetBytes(modulus),
			E: int(new(big.Int).SetBytes(exponent).Int64()),
		}
	}
	if len(keys) == 0 {
		return fmt.Errorf("%w: no usable certificates", domain.ErrGoogleSignInUnavailable)
	}
	verifier.keys = keys
	verifier.keysExpire = now.Add(cacheMaxAge(response.Header.Get("Cache-Control")))
	return nil
}

func cacheMaxAge(header string) time.Duration {
	for directive := range strings.SplitSeq(header, ",") {
		name, value, found := strings.Cut(strings.TrimSpace(directive), "=")
		if !found || !strings.EqualFold(name, "max-age") {
			continue
		}
		if seconds, err := strconv.Atoi(value); err == nil && seconds > 0 {
			return time.Duration(seconds) * time.Second
		}
	}
	return _defaultKeysMaxAge
}

func decodeSegment(segment string, target any) error {
	decoded, err := base64.RawURLEncoding.DecodeString(segment)
	if err != nil {
		return err
	}
	if err := json.Unmarshal(decoded, target); err != nil {
		return errors.New("decode token segment")
	}
	return nil
}

func parseVerified(raw json.RawMessage) bool {
	var asBool bool
	if json.Unmarshal(raw, &asBool) == nil {
		return asBool
	}
	var asString string
	return json.Unmarshal(raw, &asString) == nil && strings.EqualFold(asString, "true")
}
