package app

import (
	"context"
	"fmt"
	"log/slog"

	pushfcm "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/adapter/fcm"
	pushapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
)

func newPushDispatcher(
	ctx context.Context,
	config PushConfig,
	directory pushapplication.DeviceDirectory,
	logger *slog.Logger,
) (*pushapplication.Dispatcher, error) {
	if !config.Enabled() {
		logger.Info("push notifications are off; set FIREBASE_CREDENTIALS_FILE or FIREBASE_CREDENTIALS_BASE64 to turn them on")
		return pushapplication.NewDispatcher(nil, directory, logger), nil
	}
	sender, err := pushfcm.NewSenderFromServiceAccount(ctx, config.FirebaseCredentials)
	if err != nil {
		return nil, fmt.Errorf("create firebase messaging sender: %w", err)
	}
	return pushapplication.NewDispatcher(sender, directory, logger), nil
}
