package app

import (
	"context"
	"errors"
	"fmt"
	"strings"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

func (service *OTPService) RequestPasswordReset(ctx context.Context, email string) error {
	return service.RequestPasswordResetForRole(ctx, email, domain.Passenger)
}

func (service *OTPService) ResetPassword(ctx context.Context, email, code, password string) error {
	return service.ResetPasswordForRole(
		ctx,
		email,
		code,
		password,
		domain.Passenger,
	)
}

func (service *OTPService) VerifyPasswordResetOTP(ctx context.Context, email, code string) error {
	return service.VerifyPasswordResetOTPForRole(
		ctx,
		email,
		code,
		domain.Passenger,
	)
}

func (service *OTPService) VerifyPasswordResetOTPForRole(
	ctx context.Context,
	email string,
	code string,
	role domain.Role,
) error {
	if service == nil || service.store == nil || service.users == nil {
		return domain.ErrOTPUnavailable
	}
	normalizedEmail, ok := normalizeValidEmail(email)
	if !ok {
		return domain.ErrInvalidEmail
	}
	code = strings.TrimSpace(code)
	if code == "" {
		return domain.ErrOTPRequired
	}
	account, err := service.resetAccount(ctx, normalizedEmail, role)
	if err != nil {
		return err
	}
	if err := service.store.Verify(ctx, credentialOTPPurpose("reset", account, ""), account.Email, code); err != nil {
		if errors.Is(err, domain.ErrInvalidOTP) || errors.Is(err, domain.ErrOTPMaxAttemptsExceeded) {
			return err
		}
		service.log().WarnContext(ctx, "verify password reset otp failed", "error", err)
		return domain.ErrOTPUnavailable
	}
	return nil
}

func (service *OTPService) RequestPasswordResetForRole(ctx context.Context, email string, role domain.Role) error {
	if service == nil {
		return domain.ErrOTPUnavailable
	}
	normalizedEmail, ok := normalizeValidEmail(email)
	if !ok {
		return domain.ErrInvalidEmail
	}
	if err := service.allowRequest(ctx, "reset:"+string(role), normalizedEmail); err != nil {
		return err
	}
	account, err := service.accountForRole(ctx, normalizedEmail, role)
	if err != nil {
		if errors.Is(err, domain.ErrInvalidCredentials) || errors.Is(err, domain.ErrAccountSuspended) {
			return nil
		}
		return fmt.Errorf("find account for password reset: %w", err)
	}
	return service.requestCode(ctx, credentialOTPPurpose("reset", account, ""), account.Email)
}

func (service *OTPService) ResetPasswordForRole(
	ctx context.Context,
	email string,
	code string,
	password string,
	role domain.Role,
) error {
	if service == nil || service.store == nil || service.users == nil {
		return domain.ErrOTPUnavailable
	}
	normalizedEmail, ok := normalizeValidEmail(email)
	if !ok {
		return domain.ErrInvalidEmail
	}
	if !validNewPassword(password) {
		return domain.ErrInvalidCredentials
	}
	if isGuessablePassword(password, normalizedEmail) {
		return domain.ErrWeakPassword
	}
	code = strings.TrimSpace(code)
	if code == "" {
		return domain.ErrOTPRequired
	}
	account, err := service.resetAccount(ctx, normalizedEmail, role)
	if err != nil {
		return err
	}
	if err := service.store.Consume(ctx, credentialOTPPurpose("reset", account, ""), account.Email, code); err != nil {
		if errors.Is(err, domain.ErrInvalidOTP) || errors.Is(err, domain.ErrOTPMaxAttemptsExceeded) {
			return err
		}
		service.log().WarnContext(ctx, "consume password reset otp failed", "error", err)
		return domain.ErrOTPUnavailable
	}
	passwordHash, err := service.hashPassword(password)
	if err != nil {
		return fmt.Errorf("hash reset password: %w", err)
	}
	if err := service.users.UpdatePasswordAndRevokeSessions(ctx, account, passwordHash); err != nil {
		if errors.Is(err, domain.ErrPasswordResetStale) {
			return domain.ErrInvalidOTP
		}
		return fmt.Errorf("update reset password: %w", err)
	}
	service.revokeAccess(ctx, account.ID)
	return nil
}

func (service *OTPService) resetAccount(ctx context.Context, email string, role domain.Role) (domain.User, error) {
	account, err := service.accountForRole(ctx, email, role)
	if errors.Is(err, domain.ErrInvalidCredentials) || errors.Is(err, domain.ErrAccountSuspended) {
		return domain.User{}, domain.ErrInvalidOTP
	}
	return account, err
}
