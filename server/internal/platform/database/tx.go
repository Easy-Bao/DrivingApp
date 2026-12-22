package database

import (
	"context"
	"errors"
	"log/slog"
	"time"

	"github.com/jackc/pgx/v5"
)

// Rollback attempts cleanup even after ctx is canceled and ignores closed transactions.
func Rollback(ctx context.Context, transaction pgx.Tx) {
	if transaction == nil {
		return
	}
	if ctx == nil {
		ctx = context.Background()
	}
	rollbackCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 5*time.Second)
	defer cancel()
	if err := transaction.Rollback(rollbackCtx); err != nil && !errors.Is(err, pgx.ErrTxClosed) {
		slog.WarnContext(rollbackCtx, "rollback transaction failed", "error", err)
	}
}
