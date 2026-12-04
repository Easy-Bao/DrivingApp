package app

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

const _accountFileCleanupTimeout = 10 * time.Second

func (service *OTPService) DeleteAccount(ctx context.Context, userID int, currentPassword string) error {
	if service == nil || service.users == nil || service.deletions == nil {
		return domain.ErrRefreshSessionUnavailable
	}
	if userID <= 0 || currentPassword == "" {
		return domain.ErrCurrentPasswordIncorrect
	}
	account, err := service.users.FindByID(ctx, userID)
	if err != nil {
		if errors.Is(err, domain.ErrUserNotFound) {
			return domain.ErrCurrentPasswordIncorrect
		}
		return fmt.Errorf("load account for deletion: %w", err)
	}
	if account.ID != userID || !security.VerifyPassword(account.PasswordHash, currentPassword) {
		return domain.ErrCurrentPasswordIncorrect
	}
	if !account.IsActive() {
		return domain.ErrAccountSuspended
	}
	removedFiles, err := service.deletions.DeleteAccount(ctx, account)
	if err != nil {
		if errors.Is(err, domain.ErrPasswordResetStale) {
			return domain.ErrCurrentPasswordIncorrect
		}
		return fmt.Errorf("delete account: %w", err)
	}
	service.revokeAccess(ctx, account.ID)
	service.removeAccountFiles(ctx, removedFiles)
	return nil
}

func (service *OTPService) removeAccountFiles(ctx context.Context, keys []string) {
	if service.accountFiles == nil || len(keys) == 0 {
		return
	}
	cleanupCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), _accountFileCleanupTimeout)
	defer cancel()
	for _, key := range keys {
		if err := service.accountFiles.Delete(cleanupCtx, key); err != nil {
			service.log().WarnContext(cleanupCtx, "remove deleted account file failed", "error", err)
		}
	}
}
