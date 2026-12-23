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

type deleteAccountRequest struct {
	CurrentPassword string `json:"current_password"`
}

func (handler *Handler) DeleteAccount(writer http.ResponseWriter, request *http.Request) {
	userID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if handler.otp == nil {
		response.Error(writer, http.StatusServiceUnavailable, "Account deletion is temporarily unavailable.")
		return
	}
	if !handler.routeSecurity.AllowAuthenticationSubject(writer, request, "account-deletion:"+strconv.Itoa(userID)) {
		return
	}
	var input deleteAccountRequest
	if !decode(writer, request, &input) {
		return
	}
	if err := handler.otp.DeleteAccount(request.Context(), userID, input.CurrentPassword); err != nil {
		writeDeleteAccountError(writer, request, err)
		return
	}
	writer.WriteHeader(http.StatusNoContent)
}

// A wrong password is answered with 422, not 401, so clients do not treat it
// as an expired session and sign the user out.
func writeDeleteAccountError(writer http.ResponseWriter, request *http.Request, err error) {
	switch {
	case errors.Is(err, domain.ErrCurrentPasswordIncorrect):
		response.Error(writer, http.StatusUnprocessableEntity, "Your password is incorrect.")
	case errors.Is(err, domain.ErrAccountBusy):
		writeDeletionBlocked(writer, "account_busy", "Finish or cancel your current ride or request first.")
	case errors.Is(err, domain.ErrWalletNotSettled):
		writeDeletionBlocked(writer, "wallet_not_settled", "Settle your wallet balance first.")
	case errors.Is(err, domain.ErrAccountSuspended):
		response.Error(writer, http.StatusForbidden, "Your account has been suspended.")
	case errors.Is(err, domain.ErrRefreshSessionUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "Account deletion is temporarily unavailable.")
	default:
		slog.WarnContext(request.Context(), "account deletion failed", "error", err)
		response.Error(writer, http.StatusInternalServerError, "Account deletion is temporarily unavailable.")
	}
}

func writeDeletionBlocked(writer http.ResponseWriter, code, message string) {
	response.WriteProblem(writer, response.Problem{Status: http.StatusConflict, Code: code, Detail: message})
}
