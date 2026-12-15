package security

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"strings"
	"time"
)

var (
	ErrInvalidToken = errors.New("invalid token")
	ErrMissingToken = errors.New("missing token")
)

type TokenManager struct {
	secret      []byte
	lifetime    time.Duration
	revocations AccessRevocationStore
	logger      *slog.Logger
}

type Identity struct {
	Subject   string
	Role      string
	TokenType string
	IssuedAt  time.Time
	ExpiresAt time.Time
}

const MinimumTokenSecretBytes = 32

const (
	RolePassenger = "passenger"
	RoleDriver    = "driver"
	RoleAdmin     = "admin"
)

const (
	AccessTokenLifetime  = 30 * time.Minute
	RefreshTokenLifetime = 30 * 24 * time.Hour
	_accessTokenType     = "access"
)

func NewTokenManager(secret string) *TokenManager {
	return &TokenManager{secret: []byte(secret), lifetime: AccessTokenLifetime}
}

func (manager *TokenManager) Issue(subject string) (string, error) {
	return manager.IssueWithRole(subject, "")
}

func (manager *TokenManager) IssueWithRole(subject, role string) (string, error) {
	if manager == nil {
		return "", fmt.Errorf("token secret is required")
	}
	return manager.issue(subject, role, _accessTokenType, manager.lifetime)
}

func (manager *TokenManager) issue(subject, role, tokenType string, lifetime time.Duration) (string, error) {
	if manager == nil || len(manager.secret) == 0 {
		return "", fmt.Errorf("token secret is required")
	}
	header := encode([]byte(`{"alg":"HS256","typ":"JWT"}`))
	now := time.Now()
	claims, err := json.Marshal(struct {
		Subject   string `json:"sub"`
		Role      string `json:"role,omitempty"`
		IssuedAt  int64  `json:"iat"`
		Expires   int64  `json:"exp"`
		TokenType string `json:"token_type"`
	}{
		Subject:   subject,
		Role:      role,
		IssuedAt:  now.Unix(),
		Expires:   now.Add(lifetime).Unix(),
		TokenType: tokenType,
	})
	if err != nil {
		return "", fmt.Errorf("marshal token claims: %w", err)
	}
	payload := encode(claims)
	signature, err := manager.sign(header + "." + payload)
	if err != nil {
		return "", fmt.Errorf("sign token: %w", err)
	}
	return header + "." + payload + "." + base64.RawURLEncoding.EncodeToString(signature), nil
}

func (manager *TokenManager) Verify(rawToken string) (string, error) {
	identity, err := manager.VerifyIdentity(rawToken)
	if err != nil {
		return "", err
	}
	return identity.Subject, nil
}

func (manager *TokenManager) VerifyIdentity(rawToken string) (Identity, error) {
	identity, err := manager.verify(rawToken)
	if err != nil {
		return Identity{}, err
	}
	if identity.TokenType != _accessTokenType {
		return Identity{}, ErrInvalidToken
	}
	if manager.revokedBefore(identity) {
		return Identity{}, ErrInvalidToken
	}
	return identity, nil
}

func (manager *TokenManager) verify(rawToken string) (Identity, error) {
	if manager == nil {
		return Identity{}, ErrInvalidToken
	}
	if rawToken == "" {
		return Identity{}, ErrMissingToken
	}
	parts := strings.Split(rawToken, ".")
	if len(parts) != 3 || len(manager.secret) == 0 {
		return Identity{}, ErrInvalidToken
	}
	signature, err := base64.RawURLEncoding.DecodeString(parts[2])
	if err != nil {
		return Identity{}, ErrInvalidToken
	}
	expectedSignature, err := manager.sign(parts[0] + "." + parts[1])
	if err != nil {
		return Identity{}, fmt.Errorf("sign token for verification: %w", err)
	}
	if !hmac.Equal(signature, expectedSignature) {
		return Identity{}, ErrInvalidToken
	}
	header, err := base64.RawURLEncoding.DecodeString(parts[0])
	if err != nil {
		return Identity{}, ErrInvalidToken
	}
	var headerClaims struct {
		Algorithm string `json:"alg"`
		Type      string `json:"typ"`
	}
	invalidHeaderJSON := json.Unmarshal(header, &headerClaims) != nil
	invalidAlgorithm := headerClaims.Algorithm != "HS256"
	invalidHeaderType := headerClaims.Type != "JWT"
	if invalidHeaderJSON || invalidAlgorithm || invalidHeaderType {
		return Identity{}, ErrInvalidToken
	}
	payload, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return Identity{}, ErrInvalidToken
	}
	var claims struct {
		Subject   string `json:"sub"`
		Role      string `json:"role"`
		IssuedAt  int64  `json:"iat"`
		Expires   int64  `json:"exp"`
		TokenType string `json:"token_type"`
	}
	invalidClaimsJSON := json.Unmarshal(payload, &claims) != nil
	missingSubject := claims.Subject == ""
	expired := claims.Expires <= time.Now().Unix()
	if invalidClaimsJSON || missingSubject || expired {
		return Identity{}, ErrInvalidToken
	}
	return Identity{
		Subject:   claims.Subject,
		Role:      claims.Role,
		TokenType: claims.TokenType,
		IssuedAt:  time.Unix(claims.IssuedAt, 0).UTC(),
		ExpiresAt: time.Unix(claims.Expires, 0).UTC(),
	}, nil
}

func ValidateTokenSecret(secret string) error {
	if len([]byte(strings.TrimSpace(secret))) < MinimumTokenSecretBytes {
		return fmt.Errorf("token secret must be at least %d bytes", MinimumTokenSecretBytes)
	}
	return nil
}

func (manager *TokenManager) sign(message string) ([]byte, error) {
	hasher := hmac.New(sha256.New, manager.secret)
	if _, err := hasher.Write([]byte(message)); err != nil {
		return nil, fmt.Errorf("write token signature input: %w", err)
	}
	return hasher.Sum(nil), nil
}

func encode(value []byte) string { return base64.RawURLEncoding.EncodeToString(value) }
