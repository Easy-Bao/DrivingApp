package app

import (
	"context"
	"errors"
	"fmt"
	"strconv"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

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
	if !validNewPassword(newPassword) || isGuessablePassword(newPassword) {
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
	if account.Role != domain.Admin {
		return domain.User{}, SessionTokens{}, domain.ErrPasswordChangeForbidden
	}
	if isGuessablePassword(newPassword, account.Email, account.Name, account.Phone) {
		return domain.User{}, SessionTokens{}, domain.ErrWeakPassword
	}
	passwordHash, err := service.hashPassword(newPassword)
	if err != nil {
		return domain.User{}, SessionTokens{}, fmt.Errorf("hash new password: %w", err)
	}
	if err := service.users.UpdatePasswordAndRevokeSessions(ctx, account, passwordHash); err != nil {
		if errors.Is(err, domain.ErrPasswordResetStale) {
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
