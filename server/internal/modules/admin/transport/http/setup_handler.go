package http

import (
	"crypto/sha256"
	"crypto/subtle"
	"errors"
	"net/http"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const (
	AdminSetupTokenHeader  = "X-Admin-Setup-Token"
	setupUnavailableReason = "Admin setup is temporarily unavailable."
)

type adminSetupRequest struct {
	Email    string `json:"email"`
	Name     string `json:"name"`
	Phone    string `json:"phone"`
	Password string `json:"password"`
}

type adminSetupResponse struct {
	ID    int    `json:"id"`
	Email string `json:"email"`
	Name  string `json:"name"`
}

func requireSetupToken(expected string) func(http.Handler) http.Handler {
	expectedSum := sha256.Sum256([]byte(expected))
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			providedSum := sha256.Sum256([]byte(r.Header.Get(AdminSetupTokenHeader)))
			if subtle.ConstantTimeCompare(expectedSum[:], providedSum[:]) != 1 {
				response.Error(w, http.StatusForbidden, "The admin setup token is missing or wrong.")
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}

func (handler *Handler) SetupStatus(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.setup == nil {
		response.Error(w, http.StatusInternalServerError, setupUnavailableReason)
		return
	}
	open, err := handler.setup.SetupOpen(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, setupUnavailableReason)
		return
	}
	if !open {
		writeAdminSetupError(w, domain.ErrAdminSetupClosed, setupUnavailableReason)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) SetupAdmin(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.setup == nil {
		response.Error(w, http.StatusInternalServerError, setupUnavailableReason)
		return
	}
	var payload adminSetupRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSmallPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid admin setup payload")
		return
	}
	setup, err := domain.NewAdminSetup(payload.Email, payload.Name, payload.Phone, payload.Password)
	if err != nil {
		writeAdminSetupError(w, err, setupUnavailableReason)
		return
	}
	id, err := handler.setup.CreateFirstAdmin(r.Context(), setup, middleware.RequestIDFromRequest(r))
	if err != nil {
		writeAdminSetupError(w, err, setupUnavailableReason)
		return
	}
	response.JSON(w, http.StatusCreated, adminSetupResponse{ID: id, Email: setup.Email, Name: setup.Name})
}

func (handler *Handler) CreateOperator(w http.ResponseWriter, r *http.Request) {
	const unavailable = "Adding operators is temporarily unavailable."
	if handler == nil || handler.setup == nil {
		response.Error(w, http.StatusInternalServerError, unavailable)
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	var payload adminSetupRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSmallPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid operator payload")
		return
	}
	setup, err := domain.NewAdminSetup(payload.Email, payload.Name, payload.Phone, payload.Password)
	if err != nil {
		writeAdminSetupError(w, err, unavailable)
		return
	}
	id, err := handler.setup.AddAdmin(r.Context(), adminID, setup, middleware.RequestIDFromRequest(r))
	if err != nil {
		writeAdminSetupError(w, err, unavailable)
		return
	}
	response.JSON(w, http.StatusCreated, adminSetupResponse{ID: id, Email: setup.Email, Name: setup.Name})
}

func writeAdminSetupError(w http.ResponseWriter, err error, unavailable string) {
	switch {
	case errors.Is(err, domain.ErrAdminSetupEmail):
		response.Error(w, http.StatusUnprocessableEntity, "Enter a valid email address.")
	case errors.Is(err, domain.ErrAccountNameEmpty):
		response.Error(w, http.StatusUnprocessableEntity, "Enter a name.")
	case errors.Is(err, domain.ErrAccountNameLong):
		response.Error(w, http.StatusUnprocessableEntity, "Keep the name under 100 characters.")
	case errors.Is(err, domain.ErrAdminSetupPhone):
		response.Error(w, http.StatusUnprocessableEntity, "Enter the phone number with its country code, such as +639171234567.")
	case errors.Is(err, domain.ErrAdminSetupPassword):
		response.Error(w, http.StatusUnprocessableEntity, "Use a password of 8 to 72 characters.")
	case errors.Is(err, domain.ErrAdminSetupClosed):
		response.Error(w, http.StatusConflict, "An admin account already exists. Sign in to the console instead.")
	case errors.Is(err, domain.ErrAdminSetupEmailTaken):
		response.Error(w, http.StatusConflict, "This email already belongs to an account in the app. Use a different email for the admin.")
	case errors.Is(err, domain.ErrAdminSetupPhoneTaken):
		response.Error(w, http.StatusConflict, "This phone number already belongs to an account in the app. Use a different phone number for the admin.")
	case errors.Is(err, domain.ErrAdminSetupTaken):
		response.Error(w, http.StatusConflict, "An account with this email or phone number already exists.")
	default:
		response.Error(w, http.StatusInternalServerError, unavailable)
	}
}
