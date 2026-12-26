package http

import (
	"errors"
	"log/slog"
	"net/http"
	"strconv"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type changePasswordRequest struct {
	CurrentPassword string `json:"current_password"`
	NewPassword     string `json:"new_password"`
}

func (handler *Handler) ChangePassword(writer http.ResponseWriter, request *http.Request) {
	userID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if handler.otp == nil {
		response.Error(writer, http.StatusServiceUnavailable, "Password change is temporarily unavailable.")
		return
	}
	if !handler.routeSecurity.AllowAuthenticationSubject(writer, request, "password-change:"+strconv.Itoa(userID)) {
		return
	}
	var input changePasswordRequest
	if !decode(writer, request, &input) {
		return
	}
	account, tokens, err := handler.otp.ChangePassword(
		request.Context(),
		userID,
		input.CurrentPassword,
		input.NewPassword,
	)
	if err != nil {
		writeChangePasswordError(writer, request, err)
		return
	}
	response.JSON(writer, http.StatusOK, authSessionResponse(account, tokens, false, account.IsVerified))
}

// A wrong current password is answered with 422, not 401, so clients do not
// treat it as an expired session and sign the user out.
func writeChangePasswordError(writer http.ResponseWriter, request *http.Request, err error) {
	switch {
	case errors.Is(err, domain.ErrCurrentPasswordIncorrect):
		response.Error(writer, http.StatusUnprocessableEntity, "Your current password is incorrect.")
	case errors.Is(err, domain.ErrWeakPassword):
		response.Error(writer, http.StatusBadRequest, "Use a password of at least 8 characters that is hard to guess.")
	case errors.Is(err, domain.ErrPasswordUnchanged):
		response.Error(writer, http.StatusBadRequest, "Choose a password different from your current one.")
	case errors.Is(err, domain.ErrPasswordChangeForbidden):
		response.Error(writer, http.StatusForbidden, "You do not have permission to change your password.")
	case errors.Is(err, domain.ErrAccountSuspended):
		response.Error(writer, http.StatusForbidden, "Your account has been suspended.")
	case errors.Is(err, domain.ErrRefreshSessionUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "Password change is temporarily unavailable.")
	default:
		slog.WarnContext(request.Context(), "password change failed", "error", err)
		response.Error(writer, http.StatusInternalServerError, "Password change is temporarily unavailable.")
	}
}
