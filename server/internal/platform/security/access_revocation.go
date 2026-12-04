package security

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"
)

const _revocationLookupTimeout = 500 * time.Millisecond

type AccessRevocationStore interface {
	RevokedAfter(ctx context.Context, subject string) (time.Time, bool, error)
	RevokeBefore(ctx context.Context, subject string, at time.Time, ttl time.Duration) error
}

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

// Fails open on lookup errors so a store outage does not sign every user out; refresh sessions remain revoked in the database.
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
