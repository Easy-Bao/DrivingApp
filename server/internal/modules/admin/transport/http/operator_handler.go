package http

import (
	"context"
	"errors"
	"net/http"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const maxAccountPayloadBytes = 4 << 10

type operatorResponse struct {
	ID           int        `json:"id"`
	Name         string     `json:"name"`
	Email        string     `json:"email"`
	Phone        string     `json:"phone"`
	JoinedAt     string     `json:"joined_at"`
	LastActiveAt *time.Time `json:"last_active_at"`
	ActionCount  int64      `json:"action_count"`
	IsYou        bool       `json:"is_you"`
	standingResponse
}

type auditEventResponse struct {
	ID         int       `json:"id"`
	ActorID    int       `json:"actor_id"`
	ActorName  string    `json:"actor_name"`
	ActorRole  string    `json:"actor_role"`
	Action     string    `json:"action"`
	TargetType string    `json:"target_type"`
	TargetID   string    `json:"target_id"`
	Outcome    string    `json:"outcome"`
	CreatedAt  time.Time `json:"created_at"`
}

type renameRequest struct {
	Name string `json:"name"`
}

type auditRecorder struct {
	service *adminapp.OperatorService
}

func NewAuditRecorder(service *adminapp.OperatorService) middleware.AuditRecorder {
	if service == nil {
		return nil
	}
	return auditRecorder{service: service}
}

func (recorder auditRecorder) RecordAudit(ctx context.Context, entry middleware.AuditEntry) error {
	return recorder.service.Record(ctx, domain.AuditRecord{
		ActorID:    entry.ActorID,
		Action:     entry.Action,
		TargetType: entry.TargetType,
		TargetID:   entry.TargetID,
		RequestID:  entry.RequestID,
	})
}

func (handler *Handler) Operators(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.operators == nil {
		response.Error(w, http.StatusInternalServerError, "Operators are temporarily unavailable.")
		return
	}
	principal, ok := middleware.PrincipalFromRequest(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return
	}
	operators, hasMore, err := handler.operators.Operators(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Operators are temporarily unavailable.")
		return
	}
	items := make([]operatorResponse, 0, len(operators))
	for _, operator := range operators {
		items = append(items, operatorResponse{
			ID:               operator.ID,
			Name:             operator.Name,
			Email:            operator.Email,
			Phone:            operator.Phone,
			JoinedAt:         operator.JoinedAt.UTC().Format(time.RFC3339),
			LastActiveAt:     operator.LastActiveAt,
			ActionCount:      operator.ActionCount,
			IsYou:            operator.ID == principal.UserID,
			standingResponse: newStanding(operator.Standing),
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) AuditEvents(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.operators == nil {
		response.Error(w, http.StatusInternalServerError, "The audit log is temporarily unavailable.")
		return
	}
	view := domain.ParseAuditView(r.URL.Query().Get("view"))
	query, ok := listQueryFromRequest(w, r)
	if !ok {
		return
	}
	page, err := handler.operators.AuditEvents(r.Context(), view, query)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "The audit log is temporarily unavailable.")
		return
	}
	body := listPageBody(page, newAuditEventResponse)
	body["view"] = view
	response.JSON(w, http.StatusOK, body)
}

func newAuditEventResponse(event domain.AuditEvent) auditEventResponse {
	return auditEventResponse{
		ID:         event.ID,
		ActorID:    event.ActorID,
		ActorName:  event.ActorName,
		ActorRole:  event.ActorRole,
		Action:     event.Action,
		TargetType: event.TargetType,
		TargetID:   event.TargetID,
		Outcome:    event.Outcome,
		CreatedAt:  event.CreatedAt.UTC(),
	}
}

func (handler *Handler) UpdateMe(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.accounts == nil {
		response.Error(w, http.StatusInternalServerError, "Your account is temporarily unavailable.")
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	var payload renameRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxAccountPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid account payload")
		return
	}
	account, err := handler.accounts.Rename(r.Context(), adminID, payload.Name)
	switch {
	case errors.Is(err, domain.ErrAccountNameEmpty):
		response.Error(w, http.StatusUnprocessableEntity, "Enter your name.")
	case errors.Is(err, domain.ErrAccountNameLong):
		response.Error(w, http.StatusUnprocessableEntity, "Keep your name under 100 characters.")
	case errors.Is(err, domain.ErrAccountNotFound):
		response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
	case err != nil:
		response.Error(w, http.StatusInternalServerError, "Your account is temporarily unavailable.")
	default:
		response.JSON(w, http.StatusOK, newAccountResponse(account))
	}
}
