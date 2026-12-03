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

// DeleteAccount closes the signed-in user's account after checking their
// password. Personal details are cleared, every session is signed out, and
// the email address becomes free to register again. Trip and payment records
// stay, without the person's details.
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
			// The password or email changed between the check and the delete.
			return domain.ErrCurrentPasswordIncorrect
		}
		return fmt.Errorf("delete account: %w", err)
	}
	service.revokeAccess(ctx, account.ID)
	service.removeAccountFiles(ctx, removedFiles)
	return nil
}

// removeAccountFiles is best effort: the records no longer point at the
// files, so a failure only leaves an unreferenced file behind.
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
