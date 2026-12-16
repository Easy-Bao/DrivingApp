package middleware

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
)

const _auditWriteTimeout = 5 * time.Second

type AuditEntry struct {
	ActorID    int
	Action     string
	TargetType string
	TargetID   string
	RequestID  string
}

type AuditRecorder interface {
	RecordAudit(ctx context.Context, entry AuditEntry) error
}

func Audit(recorder AuditRecorder, logger *slog.Logger, action, targetType string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		if recorder == nil {
			return next
		}
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			recorded := &statusWriter{ResponseWriter: writer}
			next.ServeHTTP(recorded, request)
			status := recorded.status
			if status == 0 {
				status = http.StatusOK
			}
			if status < 200 || status >= 300 {
				return
			}
			principal, ok := PrincipalFromRequest(request)
			if !ok || principal.UserID <= 0 {
				return
			}
			requestID := RequestIDFromRequest(request)
			if requestID == "" {
				requestID = newRequestID()
			}
			entry := AuditEntry{
				ActorID:    principal.UserID,
				Action:     action,
				TargetType: targetType,
				TargetID:   chi.URLParam(request, "id"),
				RequestID:  requestID + "-admin",
			}
			ctx, cancel := context.WithTimeout(context.WithoutCancel(request.Context()), _auditWriteTimeout)
			defer cancel()
			if err := recorder.RecordAudit(ctx, entry); err != nil {
				if logger == nil {
					logger = slog.Default()
				}
				logger.WarnContext(ctx, "record admin audit event failed", "action", action, "error", err)
			}
		})
	}
}
