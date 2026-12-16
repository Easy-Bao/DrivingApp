package app

import (
	"context"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

type EmailChangeNotifier interface {
	NotifyEmailChanged(ctx context.Context, previousEmail, newEmail string) error
}

type AccountDeletionStore interface {
	DeleteAccount(ctx context.Context, expected domain.User) (removedFiles []string, err error)
}

type FileRemover interface {
	Delete(ctx context.Context, key string) error
}

type EmailChangeStore interface {
	UpdateEmailAndRevokeSessions(ctx context.Context, expected domain.User, newEmail string) error
}

type OTPSender interface {
	Send(ctx context.Context, email, code string) error
}

type OTPRequestLimiter interface {
	Allow(ctx context.Context, scope, email string) (bool, error)
}

type OTPStore interface {
	Put(ctx context.Context, purpose, email, code string, ttl time.Duration) error
	Verify(ctx context.Context, purpose, email, code string) error
	Consume(ctx context.Context, purpose, email, code string) error
	Delete(ctx context.Context, purpose, email string) error
}

type PendingRegistrationStore interface {
	Put(ctx context.Context, registration domain.PendingRegistration, ttl time.Duration) error
	Get(ctx context.Context, email string) (domain.PendingRegistration, error)
	RefreshTTL(ctx context.Context, email string, ttl time.Duration) error
	Delete(ctx context.Context, email string) error
}

type SessionStore interface {
	Create(ctx context.Context, session domain.RefreshSession) error
	FindActive(ctx context.Context, tokenHash string, now time.Time) (domain.RefreshSession, error)
	Rotate(ctx context.Context, tokenHash string, replacement domain.RefreshSession, now time.Time) error
	Revoke(ctx context.Context, tokenHash string, now time.Time) error
}

type TokenIssuer interface {
	Issue(subject string) (string, error)
	IssueWithRole(subject, role string) (string, error)
}

type UserStore interface {
	Create(ctx context.Context, user domain.User) (domain.User, error)
	CreateWithSession(ctx context.Context, user domain.User, session domain.RefreshSession) (domain.User, error)
	ReplaceUnverifiedDriverWithSession(
		ctx context.Context,
		staleUserID int,
		user domain.User,
		session domain.RefreshSession,
	) (domain.User, error)
	FindByEmail(ctx context.Context, email string) (domain.User, error)
	FindByID(ctx context.Context, id int) (domain.User, error)
	UpdatePasswordAndRevokeSessions(ctx context.Context, expected domain.User, passwordHash string) error
	UpgradePasswordHash(ctx context.Context, id int, expectedHash, passwordHash string) (bool, error)
}

type VerifiedUserStore interface {
	UserStore
	MarkVerified(ctx context.Context, id int) error
	MarkVerifiedWithSession(ctx context.Context, id int, session domain.RefreshSession) error
}

type RegistrationAvailabilityChecker interface {
	PhoneTakenByAnotherUser(ctx context.Context, phone string, excludeUserID int) (bool, error)
	DriverHasUploadedDocuments(ctx context.Context, driverID int) (bool, error)
}
