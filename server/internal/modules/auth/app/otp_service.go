package app

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"errors"
	"fmt"
	"log/slog"
	"math/big"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

const _otpLifetime = 10 * time.Minute

type OTPService struct {
	users         VerifiedUserStore
	emailChanges  EmailChangeStore
	emailNotifier EmailChangeNotifier
	store         OTPStore
	gateway       OTPSender
	tokens        TokenIssuer
	sessions      SessionStore
	pending       PendingRegistrationStore
	registrations *RegisterService
	accessRevoker AccessRevoker
	requests      OTPRequestLimiter
	deletions     AccountDeletionStore
	accountFiles  FileRemover
	logger        *slog.Logger
	hashPassword  func(string) (string, error)
	generateCode  func() (string, error)
}

type OTPServiceOption func(*OTPService)

type OTPDependencies struct {
	Users         VerifiedUserStore
	EmailChanges  EmailChangeStore
	EmailNotifier EmailChangeNotifier
	Store         OTPStore
	Gateway       OTPSender
	Tokens        TokenIssuer
	Sessions      SessionStore
	HashPassword  func(string) (string, error)
	GenerateCode  func() (string, error)
}

// AccessRevoker refuses access tokens already issued to an account, for
// changes that must sign out every device at once.
type AccessRevoker interface {
	RevokeSubject(ctx context.Context, subject string) error
}

func WithAccessRevoker(revoker AccessRevoker) OTPServiceOption {
	return func(service *OTPService) {
		service.accessRevoker = revoker
	}
}

// revokeAccess is best effort: refresh sessions are already revoked in the
// same database transaction, so a missed marker only leaves live access
// tokens to expire on their own.
func (service *OTPService) revokeAccess(ctx context.Context, accountID int) {
	if service.accessRevoker == nil {
		return
	}
	if err := service.accessRevoker.RevokeSubject(ctx, strconv.Itoa(accountID)); err != nil {
		service.log().WarnContext(ctx, "revoke access tokens failed", "error", err)
	}
}

// WithRequestLimiter spaces out code requests per email. Without it, codes
// are limited only per client.
// WithAccountDeletion enables closing accounts. files removes the stored files
// the account owned, such as a profile picture; it may be nil.
func WithAccountDeletion(store AccountDeletionStore, files FileRemover) OTPServiceOption {
	return func(service *OTPService) {
		service.deletions = store
		service.accountFiles = files
	}
}

func WithRequestLimiter(limiter OTPRequestLimiter) OTPServiceOption {
	return func(service *OTPService) {
		service.requests = limiter
	}
}

// allowRequest applies the per-email spacing. It runs before any account
// lookup so every email, registered or not, gets the same answer.
func (service *OTPService) allowRequest(ctx context.Context, scope, email string) error {
	if service.requests == nil {
		return nil
	}
	allowed, err := service.requests.Allow(ctx, scope, email)
	if err != nil {
		service.log().WarnContext(ctx, "check otp request spacing failed", "error", err, "scope", scope)
		return domain.ErrOTPUnavailable
	}
	if !allowed {
		return domain.ErrOTPRequestTooSoon
	}
	return nil
}

func WithPendingRegistration(
	pending PendingRegistrationStore,
	registrations *RegisterService,
) OTPServiceOption {
	return func(service *OTPService) {
		service.pending = pending
		service.registrations = registrations
	}
}

func NewOTPService(
	dependencies OTPDependencies,
	options ...OTPServiceOption,
) *OTPService {
	hashPassword := dependencies.HashPassword
	if hashPassword == nil {
		hashPassword = security.HashPassword
	}
	generateCode := dependencies.GenerateCode
	if generateCode == nil {
		generateCode = generateOTP
	}
	service := &OTPService{
		users:         dependencies.Users,
		emailChanges:  dependencies.EmailChanges,
		emailNotifier: dependencies.EmailNotifier,
		store:         dependencies.Store,
		gateway:       dependencies.Gateway,
		tokens:        dependencies.Tokens,
		sessions:      dependencies.Sessions,
		logger:        slog.Default(),
		hashPassword:  hashPassword,
		generateCode:  generateCode,
	}
	for _, option := range options {
		if option != nil {
			option(service)
		}
	}
	return service
}

func (service *OTPService) WithLogger(logger *slog.Logger) *OTPService {
	if service != nil && logger != nil {
		service.logger = logger
	}
	return service
}

func (service *OTPService) deleteOTP(ctx context.Context, purpose, email string) {
	if service == nil || service.store == nil {
		return
	}
	baseCtx := ctx
	if baseCtx == nil {
		baseCtx = context.Background()
	}
	cleanupCtx, cancel := context.WithTimeout(context.WithoutCancel(baseCtx), _otpCleanupTimeout)
	defer cancel()
	if err := service.store.Delete(cleanupCtx, purpose, email); err != nil {
		service.log().WarnContext(ctx, "remove unsent otp failed", "error", err, "purpose", purpose)
	}
}

func (service *OTPService) requestCode(ctx context.Context, purpose, email string) error {
	if service == nil || service.store == nil || service.gateway == nil {
		return domain.ErrOTPUnavailable
	}
	code, err := service.generateOTP()
	if err != nil {
		return fmt.Errorf("generate otp: %w", err)
	}
	if err := service.store.Put(ctx, purpose, email, code, _otpLifetime); err != nil {
		service.log().WarnContext(ctx, "store otp failed", "error", err, "purpose", purpose)
		return fmt.Errorf("%w: store otp: %w", domain.ErrOTPUnavailable, err)
	}
	if err := service.gateway.Send(ctx, email, code); err != nil {
		service.deleteOTP(ctx, purpose, email)
		service.log().WarnContext(ctx, "send otp failed", "error", err, "purpose", purpose)
		return fmt.Errorf("%w: send otp: %w", domain.ErrOTPUnavailable, err)
	}
	return nil
}

func (service *OTPService) account(ctx context.Context, email string) (domain.User, error) {
	if service == nil || service.users == nil {
		return domain.User{}, domain.ErrOTPUnavailable
	}
	return service.users.FindByEmail(ctx, strings.ToLower(strings.TrimSpace(email)))
}

func (service *OTPService) accountForRole(ctx context.Context, email string, role domain.Role) (domain.User, error) {
	account, err := service.account(ctx, email)
	if err != nil {
		if errors.Is(err, domain.ErrOTPUnavailable) {
			return domain.User{}, err
		}
		if errors.Is(err, domain.ErrUserNotFound) {
			return domain.User{}, domain.ErrInvalidCredentials
		}
		service.log().WarnContext(ctx, "find account for role-scoped operation failed", "error", err)
		return domain.User{}, domain.ErrOTPUnavailable
	}
	if account.ID == 0 || account.Role != role {
		return domain.User{}, domain.ErrInvalidCredentials
	}
	if !account.IsActive() {
		return domain.User{}, domain.ErrAccountSuspended
	}
	return account, nil
}

func credentialOTPPurpose(purpose string, account domain.User, target string) string {
	state := fmt.Sprintf("%d\x00%s\x00%s\x00%s\x00%s", account.ID, account.Role, account.Email, account.PasswordHash, target)
	return fmt.Sprintf("%s:%x", purpose, sha256.Sum256([]byte(state)))
}

func (service *OTPService) log() *slog.Logger {
	if service != nil && service.logger != nil {
		return service.logger
	}
	return slog.Default()
}

func (service *OTPService) generateOTP() (string, error) {
	if service != nil && service.generateCode != nil {
		return service.generateCode()
	}
	return generateOTP()
}

var _maxOTP = big.NewInt(1_000_000)

func GenerateOTP() (string, error) {
	return generateOTP()
}

func generateOTP() (string, error) {
	n, err := rand.Int(rand.Reader, _maxOTP)
	if err != nil {
		return "", fmt.Errorf("read otp randomness: %w", err)
	}
	return fmt.Sprintf("%06d", n.Int64()), nil
}
