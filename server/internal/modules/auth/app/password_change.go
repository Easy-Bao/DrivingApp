package app

import (
	"context"
	"errors"
	"fmt"
	"strconv"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

// ChangePassword replaces a signed-in user's password after checking the
// current one. Every existing session is signed out, including ones on other
// devices, and the caller gets a fresh session so it stays signed in.
func (service *OTPService) ChangePassword(
	ctx context.Context,
	userID int,
	currentPassword string,
	newPassword string,
) (domain.User, SessionTokens, error) {
	if service == nil || service.users == nil || service.tokens == nil || service.sessions == nil {
		return domain.User{}, SessionTokens{}, domain.ErrRefreshSessionUnavailable
	}
	if userID <= 0 || currentPassword == "" {
		return domain.User{}, SessionTokens{}, domain.ErrCurrentPasswordIncorrect
	}
	if !validNewPassword(newPassword) {
		return domain.User{}, SessionTokens{}, domain.ErrWeakPassword
	}
	if newPassword == currentPassword {
		return domain.User{}, SessionTokens{}, domain.ErrPasswordUnchanged
	}
	account, err := service.users.FindByID(ctx, userID)
	if err != nil {
		if errors.Is(err, domain.ErrUserNotFound) {
			return domain.User{}, SessionTokens{}, domain.ErrCurrentPasswordIncorrect
		}
		return domain.User{}, SessionTokens{}, fmt.Errorf("load account for password change: %w", err)
	}
	if account.ID != userID || !security.VerifyPassword(account.PasswordHash, currentPassword) {
		return domain.User{}, SessionTokens{}, domain.ErrCurrentPasswordIncorrect
	}
	if !account.IsActive() {
		return domain.User{}, SessionTokens{}, domain.ErrAccountSuspended
	}
	passwordHash, err := service.hashPassword(newPassword)
	if err != nil {
		return domain.User{}, SessionTokens{}, fmt.Errorf("hash new password: %w", err)
	}
	if err := service.users.UpdatePasswordAndRevokeSessions(ctx, account, passwordHash); err != nil {
		if errors.Is(err, domain.ErrPasswordResetStale) {
			// The password changed between the check and the update.
			return domain.User{}, SessionTokens{}, domain.ErrCurrentPasswordIncorrect
		}
		return domain.User{}, SessionTokens{}, fmt.Errorf("update password: %w", err)
	}
	service.revokeAccess(ctx, account.ID)
	tokens, err := IssueSessionTokens(ctx, service.sessions, service.tokens, strconv.Itoa(account.ID), account.Role)
	if err != nil {
		return domain.User{}, SessionTokens{}, fmt.Errorf("issue session after password change: %w", err)
	}
	account.PasswordHash = passwordHash
	return account, tokens, nil
}

func validNewPassword(password string) bool {
	return len(password) >= 8 && len([]byte(password)) <= 72
}
