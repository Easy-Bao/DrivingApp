package app

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

func (service *OTPService) RequestEmailChange(
	ctx context.Context,
	userID int,
	currentPassword string,
	newEmail string,
) error {
	if service == nil || service.users == nil || service.emailChanges == nil ||
		service.store == nil || service.gateway == nil {
		return domain.ErrOTPUnavailable
	}
	if userID <= 0 || currentPassword == "" {
		return domain.ErrInvalidCredentials
	}
	newEmail, err := normalizeChangeEmail(newEmail)
	if err != nil {
		return err
	}
	account, err := service.users.FindByID(ctx, userID)
	if err != nil {
		if !errors.Is(err, domain.ErrUserNotFound) {
			service.log().WarnContext(ctx, "load account for email change failed", "error", err)
			return domain.ErrOTPUnavailable
		}
		return domain.ErrInvalidCredentials
	}
	if account.ID != userID || !account.IsVerified || !security.VerifyPassword(account.PasswordHash, currentPassword) {
		return domain.ErrInvalidCredentials
	}
	if !account.IsActive() {
		return domain.ErrAccountSuspended
	}
	if account.Role == domain.Driver {
		return domain.ErrDriverEmailLocked
	}
	if strings.EqualFold(strings.TrimSpace(account.Email), newEmail) {
		return domain.ErrEmailUnchanged
	}
	if err := service.ensureEmailAvailable(ctx, userID, newEmail); err != nil {
		return err
	}

	code, err := service.generateOTP()
	if err != nil {
		return fmt.Errorf("generate email change otp: %w", err)
	}
	purpose := credentialOTPPurpose("email-change", account, newEmail)
	userKey := strconv.Itoa(userID)
	if err := service.store.Put(ctx, purpose, userKey, code, _otpLifetime); err != nil {
		service.log().WarnContext(ctx, "store email change otp failed", "error", err)
		return domain.ErrOTPUnavailable
	}
	if err := service.gateway.Send(ctx, newEmail, code); err != nil {
		service.deleteOTP(ctx, purpose, userKey)
		service.log().WarnContext(ctx, "send email change otp failed", "error", err)
		return domain.ErrOTPUnavailable
	}
	return nil
}

func (service *OTPService) ConfirmEmailChange(
	ctx context.Context,
	userID int,
	newEmail string,
	code string,
) error {
	if service == nil || service.users == nil || service.emailChanges == nil || service.store == nil {
		return domain.ErrOTPUnavailable
	}
	if userID <= 0 {
		return domain.ErrInvalidCredentials
	}
	newEmail, err := normalizeChangeEmail(newEmail)
	if err != nil {
		return err
	}
	code = strings.TrimSpace(code)
	if code == "" {
		return domain.ErrOTPRequired
	}
	account, err := service.users.FindByID(ctx, userID)
	if err != nil {
		if !errors.Is(err, domain.ErrUserNotFound) {
			service.log().WarnContext(ctx, "load account to confirm email change failed", "error", err)
			return domain.ErrOTPUnavailable
		}
		return domain.ErrInvalidCredentials
	}
	if account.ID != userID || !account.IsVerified {
		return domain.ErrInvalidCredentials
	}
	if !account.IsActive() {
		return domain.ErrAccountSuspended
	}
	if account.Role == domain.Driver {
		return domain.ErrDriverEmailLocked
	}
	if strings.EqualFold(strings.TrimSpace(account.Email), newEmail) {
		return domain.ErrEmailUnchanged
	}
	if err := service.ensureEmailAvailable(ctx, userID, newEmail); err != nil {
		return err
	}

	purpose := credentialOTPPurpose("email-change", account, newEmail)
	userKey := strconv.Itoa(userID)
	if err := service.store.Consume(ctx, purpose, userKey, code); err != nil {
		if errors.Is(err, domain.ErrInvalidOTP) || errors.Is(err, domain.ErrOTPMaxAttemptsExceeded) {
			return err
		}
		service.log().WarnContext(ctx, "consume email change otp failed", "error", err)
		return domain.ErrOTPUnavailable
	}
	if err := service.emailChanges.UpdateEmailAndRevokeSessions(ctx, account, newEmail); err != nil {
		if errors.Is(err, domain.ErrEmailTaken) || errors.Is(err, domain.ErrEmailChangeStale) {
			return err
		}
		service.log().WarnContext(ctx, "update verified account email failed", "error", err)
		return domain.ErrOTPUnavailable
	}
	service.revokeAccess(ctx, account.ID)
	if service.emailNotifier != nil {
		baseCtx := ctx
		if baseCtx == nil {
			baseCtx = context.Background()
		}
		notifyCtx, cancelNotify := context.WithTimeout(
			context.WithoutCancel(baseCtx),
			_emailChangeNotifyTimeout,
		)
		notifyErr := service.emailNotifier.NotifyEmailChanged(notifyCtx, account.Email, newEmail)
		cancelNotify()
		if notifyErr != nil {
			service.log().WarnContext(ctx, "notify previous email after account change failed", "error", notifyErr)
		}
	}
	return nil
}

const (
	_emailChangeNotifyTimeout = 10 * time.Second
	_otpCleanupTimeout        = 2 * time.Second
)

func (service *OTPService) ensureEmailAvailable(ctx context.Context, userID int, email string) error {
	account, err := service.users.FindByEmail(ctx, email)
	if err == nil {
		if account.ID != 0 && account.ID != userID {
			return domain.ErrEmailTaken
		}
		return nil
	}
	if errors.Is(err, domain.ErrUserNotFound) {
		return nil
	}
	service.log().WarnContext(ctx, "check email availability failed", "error", err)
	return domain.ErrOTPUnavailable
}

func normalizeChangeEmail(raw string) (string, error) {
	email, ok := normalizeValidEmail(raw)
	if !ok {
		return "", domain.ErrInvalidEmail
	}
	return email, nil
}
