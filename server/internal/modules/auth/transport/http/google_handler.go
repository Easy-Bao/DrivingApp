package http

import (
	"errors"
	"log/slog"
	"net/http"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type GoogleSignInRequest struct {
	IDToken     string `json:"id_token"`
	Role        string `json:"role"`
	Name        string `json:"name"`
	Phone       string `json:"phone"`
	VehicleType string `json:"vehicle_type"`
	PlateNumber string `json:"plate_number"`
}

func (handler *Handler) GoogleSignIn(w http.ResponseWriter, r *http.Request) {
	var input GoogleSignInRequest
	if !decode(w, r, &input) {
		return
	}
	role := domain.Role(input.Role)
	if role != domain.Passenger && role != domain.Driver {
		response.Error(w, http.StatusBadRequest, "role must be passenger or driver")
		return
	}
	result, err := handler.google.SignIn(r.Context(), authapp.GoogleSignInInput{
		IDToken:     input.IDToken,
		Role:        role,
		Name:        input.Name,
		Phone:       input.Phone,
		VehicleType: input.VehicleType,
		PlateNumber: input.PlateNumber,
	})
	if err != nil {
		writeGoogleError(w, r, err, role)
		return
	}
	if result.NeedsProfile {
		response.JSON(w, http.StatusOK, map[string]any{
			"success": true,
			"data": map[string]any{
				"needsProfile": true,
				"email":        result.Email,
				"name":         result.Name,
			},
		})
		return
	}
	response.JSON(w, http.StatusOK, authSessionResponse(result.Account, result.Tokens, false, false))
}

func writeGoogleError(w http.ResponseWriter, r *http.Request, err error, role domain.Role) {
	switch {
	case errors.Is(err, domain.ErrInvalidGoogleToken):
		response.Error(w, http.StatusUnauthorized, "Google sign-in failed. Please try again.")
	case errors.Is(err, domain.ErrGoogleSignInUnavailable):
		slog.WarnContext(r.Context(), "google sign-in unavailable", "error", err)
		response.Error(w, http.StatusServiceUnavailable, "Google sign-in is not available right now.")
	case errors.Is(err, domain.ErrAccountRoleMismatch):
		message := "This email belongs to a passenger account. Use the passenger app."
		if role == domain.Passenger {
			message = "This email belongs to a driver account. Use the driver app."
		}
		response.Error(w, http.StatusConflict, message)
	case errors.Is(err, domain.ErrAccountSuspended):
		response.Error(w, http.StatusForbidden, safeAuthError(err))
	case errors.Is(err, domain.ErrInvalidProfile), errors.Is(err, domain.ErrInvalidRole):
		response.Error(w, http.StatusBadRequest, "Check your name, phone number and vehicle details.")
	case errors.Is(err, domain.ErrAccountConflict):
		response.Error(w, http.StatusConflict, safeAuthError(err))
	default:
		slog.ErrorContext(r.Context(), "google sign-in failed", "error", err)
		response.Error(w, http.StatusInternalServerError, "An unexpected error occurred.")
	}
}
