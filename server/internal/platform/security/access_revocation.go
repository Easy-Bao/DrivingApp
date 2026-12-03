package security

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"
)

const _revocationLookupTimeout = 500 * time.Millisecond

// AccessRevocationStore keeps, per subject, the moment before which every
// access token is refused. Access tokens are stateless, so this is how a
// password reset, email change or sign-out everywhere takes effect before the
// tokens already handed out expire on their own.
type AccessRevocationStore interface {
	RevokedAfter(ctx context.Context, subject string) (time.Time, bool, error)
	RevokeBefore(ctx context.Context, subject string, at time.Time, ttl time.Duration) error
}

// WithAccessRevocations makes VerifyIdentity refuse tokens issued before the
// subject's latest revocation.
func (manager *TokenManager) WithAccessRevocations(
	store AccessRevocationStore,
	logger *slog.Logger,
) *TokenManager {
	if manager != nil {
		manager.revocations = store
		manager.logger = logger
	}
	return manager
}

// RevokeSubject refuses every access token issued to the subject up to now.
// The marker only needs to outlive the longest access token.
func (manager *TokenManager) RevokeSubject(ctx context.Context, subject string) error {
	if manager == nil || manager.revocations == nil {
		return nil
	}
	if subject == "" {
		return errors.New("revocation subject is required")
	}
	lifetime := manager.lifetime
	if lifetime <= 0 {
		lifetime = AccessTokenLifetime
	}
	if err := manager.revocations.RevokeBefore(ctx, subject, time.Now(), lifetime+time.Minute); err != nil {
		return fmt.Errorf("revoke access tokens: %w", err)
	}
	return nil
}

// revokedBefore fails open on lookup errors: an unavailable revocation store
// must not sign every user out, and refresh sessions are still revoked in the
// database.
func (manager *TokenManager) revokedBefore(identity Identity) bool {
	if manager.revocations == nil {
		return false
	}
	ctx, cancel := context.WithTimeout(context.Background(), _revocationLookupTimeout)
	defer cancel()
	revokedAt, found, err := manager.revocations.RevokedAfter(ctx, identity.Subject)
	if err != nil {
		if manager.logger != nil {
			manager.logger.Warn("read access token revocation failed", "error", err)
		}
		return false
	}
	return found && identity.IssuedAt.Before(revokedAt.Truncate(time.Second))
}
