package app

import (
	"context"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

// EmailChangeNotifier alerts the previous address after a verified email change.
type EmailChangeNotifier interface {
	NotifyEmailChanged(ctx context.Context, previousEmail, newEmail string) error
}

// AccountDeletionStore closes an account in one transaction: it refuses while
// the account has a ride or request in progress, clears personal data while
// keeping trip records, and signs out every session. It returns the storage
// keys of files that belonged to the account.
type AccountDeletionStore interface {
	DeleteAccount(ctx context.Context, expected domain.User) (removedFiles []string, err error)
}

// FileRemover deletes a stored file by key.
type FileRemover interface {
	Delete(ctx context.Context, key string) error
}

type EmailChangeStore interface {
	UpdateEmailAndRevokeSessions(ctx context.Context, expected domain.User, newEmail string) error
}

// OTPSender isolates OTP use cases from the delivery provider.
type OTPSender interface {
	Send(ctx context.Context, email, code string) error
}

// OTPRequestLimiter spaces out code requests for one email, so nobody can
// flood an inbox or keep replacing someone else's code. Allow reports whether
// a code may be sent now and, if so, counts this request.
type OTPRequestLimiter interface {
	Allow(ctx context.Context, scope, email string) (bool, error)
}

// OTPStore owns the short-lived, single-use state used by verification flows.
type OTPStore interface {
	Put(ctx context.Context, purpose, email, code string, ttl time.Duration) error
	Verify(ctx context.Context, purpose, email, code string) error
	Consume(ctx context.Context, purpose, email, code string) error
	Delete(ctx context.Context, purpose, email string) error
}

// PendingRegistrationStore keeps incomplete registrations out of the user store
// until verification succeeds.
type PendingRegistrationStore interface {
	Put(ctx context.Context, registration domain.PendingRegistration, ttl time.Duration) error
	Get(ctx context.Context, email string) (domain.PendingRegistration, error)
	RefreshTTL(ctx context.Context, email string, ttl time.Duration) error
	Delete(ctx context.Context, email string) error
}

// SessionStore owns refresh-token rotation and revocation state. Implementations
// must preserve rotation atomicity.
type SessionStore interface {
	Create(ctx context.Context, session domain.RefreshSession) error
	FindActive(ctx context.Context, tokenHash string, now time.Time) (domain.RefreshSession, error)
	Rotate(ctx context.Context, tokenHash string, replacement domain.RefreshSession, now time.Time) error
	Revoke(ctx context.Context, tokenHash string, now time.Time) error
}

// TokenIssuer keeps token signing behind the auth application boundary.
type TokenIssuer interface {
	Issue(subject string) (string, error)
	IssueWithRole(subject, role string) (string, error)
}

// UserStore isolates account commands and queries from persistence details.
type UserStore interface {
	Create(ctx context.Context, user domain.User) (domain.User, error)
	CreateWithSession(ctx context.Context, user domain.User, session domain.RefreshSession) (domain.User, error)
	FindByEmail(ctx context.Context, email string) (domain.User, error)
	FindByID(ctx context.Context, id int) (domain.User, error)
	UpdatePasswordAndRevokeSessions(ctx context.Context, expected domain.User, passwordHash string) error
	// UpgradePasswordHash replaces expectedHash with passwordHash only while
	// expectedHash is still current, so a concurrent password change wins.
	// It reports whether the stored hash was replaced.
	UpgradePasswordHash(ctx context.Context, id int, expectedHash, passwordHash string) (bool, error)
}

// VerifiedUserStore adds the state change required after OTP verification.
type VerifiedUserStore interface {
	UserStore
	MarkVerified(ctx context.Context, id int) error
	MarkVerifiedWithSession(ctx context.Context, id int, session domain.RefreshSession) error
}
