package http

import (
	"errors"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type accountResponse struct {
	ID       int    `json:"id"`
	Name     string `json:"name"`
	Email    string `json:"email"`
	Phone    string `json:"phone"`
	Role     string `json:"role"`
	JoinedAt string `json:"joined_at"`
}

func newAccountResponse(account domain.Account) accountResponse {
	joinedAt := ""
	if !account.JoinedAt.IsZero() {
		joinedAt = account.JoinedAt.UTC().Format(time.RFC3339)
	}
	return accountResponse{
		ID:       account.ID,
		Name:     account.Name,
		Email:    account.Email,
		Phone:    account.Phone,
		Role:     account.Role,
		JoinedAt: joinedAt,
	}
}

func (handler *Handler) Me(w http.ResponseWriter, r *http.Request) {
	principal, ok := middleware.PrincipalFromRequest(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return
	}
	if handler == nil || handler.accounts == nil {
		response.Error(w, http.StatusInternalServerError, "Your account is temporarily unavailable.")
		return
	}
	account, err := handler.accounts.Current(r.Context(), principal.UserID)
	if errors.Is(err, domain.ErrAccountNotFound) {
		response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return
	}
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Your account is temporarily unavailable.")
		return
	}
	if account.Status != "active" {
		response.Error(w, http.StatusForbidden, "This account is not active.")
		return
	}
	response.JSON(w, http.StatusOK, newAccountResponse(account))
}
