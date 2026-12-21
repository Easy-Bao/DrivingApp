package http

import (
	"errors"
	"log/slog"
	"net/http"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type Handler struct {
	register      *authapp.RegisterService
	authenticate  *authapp.AuthenticateService
	otp           *authapp.OTPService
	google        *authapp.GoogleSignInService
	verifier      *security.TokenManager
	routeSecurity *middleware.RouteSecurity
}

type Dependencies struct {
	Register      *authapp.RegisterService
	Authenticate  *authapp.AuthenticateService
	OTP           *authapp.OTPService
	Google        *authapp.GoogleSignInService
	Verifier      *security.TokenManager
	RouteSecurity *middleware.RouteSecurity
}

func NewHandler(dependencies Dependencies) *Handler {
	return &Handler{
		register:      dependencies.Register,
		authenticate:  dependencies.Authenticate,
		otp:           dependencies.OTP,
		google:        dependencies.Google,
		verifier:      dependencies.Verifier,
		routeSecurity: dependencies.RouteSecurity,
	}
}
func (handler *Handler) PassengerRegister(w http.ResponseWriter, r *http.Request) {
	handler.registerAccount(w, r, domain.Passenger)
}
func (handler *Handler) DriverRegister(w http.ResponseWriter, r *http.Request) {
	handler.registerAccount(w, r, domain.Driver)
}
func (handler *Handler) registerAccount(w http.ResponseWriter, r *http.Request, role domain.Role) {
	var input RegistrationRequest
	if !decode(w, r, &input) {
		return
	}
	handler.registerDecoded(w, r, input, role)
}

func (handler *Handler) GenericRegister(w http.ResponseWriter, r *http.Request) {
	var input GenericRegistrationRequest
	if !decode(w, r, &input) {
		return
	}
	handler.registerDecoded(
		w,
		r,
		input.RegistrationRequest,
		domain.Role(input.Role),
	)
}

func (handler *Handler) registerDecoded(
	w http.ResponseWriter,
	r *http.Request,
	input RegistrationRequest,
	role domain.Role,
) {
	if role != domain.Passenger && role != domain.Driver {
		response.Error(w, http.StatusBadRequest, "role must be passenger or driver")
		return
	}
	if handler.otp == nil {
		response.Error(w, http.StatusServiceUnavailable, "account verification is unavailable")
		return
	}
	pending, err := handler.otp.RegisterPending(r.Context(), toRegisterInput(input), role)
	if err != nil {
		if errors.Is(err, domain.ErrOTPRequestTooSoon) {
			w.Header().Set("Retry-After", "60")
		}
		response.Error(w, registrationErrorStatus(err), safeAuthError(err))
		return
	}
	response.JSON(w, http.StatusAccepted, map[string]any{
		"success": true,
		"data": map[string]any{
			"email":             pending.Email,
			"needsVerification": true,
		},
	})
}
func (handler *Handler) Login(w http.ResponseWriter, r *http.Request) {
	handler.login(w, r, "")
}

func (handler *Handler) PassengerLogin(w http.ResponseWriter, r *http.Request) {
	handler.login(w, r, domain.Passenger)
}

func (handler *Handler) DriverLogin(w http.ResponseWriter, r *http.Request) {
	handler.login(w, r, domain.Driver)
}

func (handler *Handler) AdminLogin(w http.ResponseWriter, r *http.Request) {
	handler.login(w, r, domain.Admin)
}

func (handler *Handler) RefreshToken(w http.ResponseWriter, r *http.Request) {
	var input RefreshToken
	if !decode(w, r, &input) {
		return
	}
	tokens, err := handler.authenticate.Refresh(r.Context(), input.Token)
	if err != nil {
		status := http.StatusServiceUnavailable
		if errors.Is(err, domain.ErrAccountSuspended) {
			status = http.StatusForbidden
		} else if errors.Is(err, domain.ErrInvalidRefreshToken) {
			status = http.StatusUnauthorized
		}
		response.Error(w, status, safeAuthError(err))
		return
	}
	response.JSON(w, http.StatusOK, map[string]any{
		"success": true,
		"data": map[string]any{
			"token":        tokens.AccessToken,
			"refreshToken": tokens.RefreshToken,
		},
	})
}

func (handler *Handler) Logout(w http.ResponseWriter, r *http.Request) {
	var input RefreshToken
	if !decode(w, r, &input) {
		return
	}
	if err := handler.authenticate.Logout(r.Context(), input.Token); err != nil {
		status := http.StatusServiceUnavailable
		if errors.Is(err, domain.ErrInvalidRefreshToken) {
			status = http.StatusUnauthorized
		}
		response.Error(w, status, safeAuthError(err))
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) login(w http.ResponseWriter, r *http.Request, role domain.Role) {
	var input LoginRequest
	if !decode(w, r, &input) {
		return
	}
	if input.Role != "" {
		requestedRole := domain.Role(input.Role)
		knownRole := requestedRole == domain.Passenger || requestedRole == domain.Driver ||
			(requestedRole == domain.Admin && role == domain.Admin)
		if !knownRole || (role != "" && role != requestedRole) {
			response.Error(w, http.StatusBadRequest, "role must match the login endpoint")
			return
		}
		role = requestedRole
	}
	email := domain.NormalizeEmail(input.Email)
	if !handler.routeSecurity.AllowAuthenticationSubject(w, r, email) {
		return
	}
	account, tokens, err := handler.authenticate.ExecuteSessionAs(r.Context(), email, input.Password, role)
	if err != nil {
		switch {
		case errors.Is(err, domain.ErrAccountSuspended):
			response.Error(w, http.StatusForbidden, safeAuthError(err))
		case errors.Is(err, domain.ErrVerificationRequired):
			handler.respondVerificationRequired(w, r, account.Email)
		case errors.Is(err, domain.ErrInvalidCredentials), errors.Is(err, domain.ErrUserNotFound):
			response.Error(w, http.StatusUnauthorized, "email or password is incorrect")
		default:
			response.Error(w, http.StatusInternalServerError, "An unexpected error occurred.")
		}
		return
	}
	response.JSON(w, http.StatusOK, authSessionResponse(
		account,
		tokens,
		!account.IsVerified,
		false,
	))
}

func (handler *Handler) respondVerificationRequired(w http.ResponseWriter, r *http.Request, email string) {
	if handler.otp != nil {
		if err := handler.otp.RequestVerification(r.Context(), email); err != nil {
			slog.WarnContext(r.Context(), "send verification code after login failed", "error", err)
		}
	}
	response.JSON(w, http.StatusOK, map[string]any{
		"success": true,
		"data": map[string]any{
			"email":             email,
			"needsVerification": true,
		},
	})
}

func (handler *Handler) RequestOTP(w http.ResponseWriter, r *http.Request) {
	handler.requestOTPForRole(w, r, domain.Passenger)
}

func (handler *Handler) DriverRequestOTP(w http.ResponseWriter, r *http.Request) {
	handler.requestOTPForRole(w, r, domain.Driver)
}

func (handler *Handler) requestOTPForRole(w http.ResponseWriter, r *http.Request, role domain.Role) {
	if handler.otp == nil {
		response.Error(w, http.StatusServiceUnavailable, "otp delivery is unavailable")
		return
	}
	var input OTPRequest
	if !decode(w, r, &input) {
		return
	}
	if err := handler.otp.RequestVerificationFor(r.Context(), input.Email, role); err != nil {
		writeOTPError(w, err)
		return
	}
	response.JSON(w, http.StatusAccepted, map[string]any{"success": true, "data": map[string]bool{"sent": true}})
}

func (handler *Handler) VerifyOTP(w http.ResponseWriter, r *http.Request) {
	handler.verifyOTPForRole(w, r, domain.Passenger)
}

func (handler *Handler) DriverVerifyOTP(w http.ResponseWriter, r *http.Request) {
	handler.verifyOTPForRole(w, r, domain.Driver)
}

func (handler *Handler) verifyOTPForRole(w http.ResponseWriter, r *http.Request, role domain.Role) {
	if handler.otp == nil {
		response.Error(w, http.StatusServiceUnavailable, "otp delivery is unavailable")
		return
	}
	var input OTPVerification
	if !decode(w, r, &input) {
		return
	}

	verify := handler.otp.VerifyPassengerSession
	if role == domain.Driver {
		verify = handler.otp.VerifyDriverSession
	}
	account, tokens, err := verify(r.Context(), input.Email, input.Code)
	if err != nil {
		writeOTPError(w, err)
		return
	}
	response.JSON(w, http.StatusOK, authSessionResponse(
		account,
		tokens,
		false,
		true,
	))
}

func (handler *Handler) ForgotPassword(w http.ResponseWriter, r *http.Request) {
	handler.forgotPasswordForRole(w, r, domain.Passenger)
}

func (handler *Handler) DriverForgotPassword(w http.ResponseWriter, r *http.Request) {
	handler.forgotPasswordForRole(w, r, domain.Driver)
}

func (handler *Handler) AdminForgotPassword(w http.ResponseWriter, r *http.Request) {
	handler.forgotPasswordForRole(w, r, domain.Admin)
}

func (handler *Handler) forgotPasswordForRole(w http.ResponseWriter, r *http.Request, role domain.Role) {
	if handler.otp == nil {
		response.Error(w, http.StatusServiceUnavailable, "otp delivery is unavailable")
		return
	}
	var input OTPRequest
	if !decode(w, r, &input) {
		return
	}
	if err := handler.otp.RequestPasswordResetForRole(r.Context(), input.Email, role); err != nil {
		writeOTPError(w, err)
		return
	}
	response.JSON(w, http.StatusOK, map[string]any{"success": true, "data": map[string]bool{"success": true}})
}

func (handler *Handler) VerifyResetOTP(w http.ResponseWriter, r *http.Request) {
	handler.verifyResetOTPForRole(w, r, domain.Passenger)
}

func (handler *Handler) DriverVerifyResetOTP(w http.ResponseWriter, r *http.Request) {
	handler.verifyResetOTPForRole(w, r, domain.Driver)
}

func (handler *Handler) verifyResetOTPForRole(w http.ResponseWriter, r *http.Request, role domain.Role) {
	if handler.otp == nil {
		response.Error(w, http.StatusServiceUnavailable, "otp delivery is unavailable")
		return
	}
	var input OTPVerification
	if !decode(w, r, &input) {
		return
	}
	if err := handler.otp.VerifyPasswordResetOTPForRole(
		r.Context(),
		input.Email,
		input.Code,
		role,
	); err != nil {
		writeOTPError(w, err)
		return
	}
	response.JSON(w, http.StatusOK, map[string]any{"success": true, "data": map[string]bool{"verified": true}})
}

func (handler *Handler) ResetPassword(w http.ResponseWriter, r *http.Request) {
	handler.resetPasswordForRole(w, r, domain.Passenger)
}

func (handler *Handler) DriverResetPassword(w http.ResponseWriter, r *http.Request) {
	handler.resetPasswordForRole(w, r, domain.Driver)
}

func (handler *Handler) AdminResetPassword(w http.ResponseWriter, r *http.Request) {
	handler.resetPasswordForRole(w, r, domain.Admin)
}

func (handler *Handler) resetPasswordForRole(w http.ResponseWriter, r *http.Request, role domain.Role) {
	if handler.otp == nil {
		response.Error(w, http.StatusServiceUnavailable, "otp delivery is unavailable")
		return
	}
	var input PasswordReset
	if !decode(w, r, &input) {
		return
	}
	if err := handler.otp.ResetPasswordForRole(
		r.Context(),
		input.Email,
		input.Code,
		input.NewPassword,
		role,
	); err != nil {
		writeOTPError(w, err)
		return
	}
	response.JSON(w, http.StatusOK, map[string]any{"success": true, "message": "password reset successful"})
}

func toRegisterInput(input RegistrationRequest) authapp.RegisterInput {
	return authapp.RegisterInput{
		Email:       input.Email,
		Phone:       input.Phone,
		Name:        input.Name,
		Password:    input.Password,
		VehicleType: input.VehicleType,
		PlateNumber: input.PlateNumber,
	}
}

func decode(w http.ResponseWriter, r *http.Request, value any) bool {
	if sharedrequest.DecodeJSONV2(w, r, value, 16<<10) != nil {
		response.Error(w, http.StatusBadRequest, "invalid JSON")
		return false
	}
	return true
}
func safeAuthError(err error) string {
	switch {
	case errors.Is(err, domain.ErrEmailTaken):
		return "That email is already registered."
	case errors.Is(err, domain.ErrAccountConflict):
		return "That email or phone number is already registered."
	case errors.Is(err, domain.ErrInvalidCredentials):
		return "The email or password is incorrect."
	case errors.Is(err, domain.ErrWeakPassword):
		return "Choose a password that is harder to guess."
	case errors.Is(err, domain.ErrInvalidEmail):
		return "Enter a valid email address."
	case errors.Is(err, domain.ErrInvalidRole):
		return "Choose a valid account type."
	case errors.Is(err, domain.ErrOTPRequired):
		return "Enter the verification code to continue."
	case errors.Is(err, domain.ErrInvalidOTP):
		return "That verification code is invalid or expired."
	case errors.Is(err, domain.ErrOTPMaxAttemptsExceeded):
		return "Too many code attempts. Request a new verification code to try again."
	case errors.Is(err, domain.ErrOTPRequestTooSoon):
		return "A code was sent recently. Wait a minute, then try again."
	case errors.Is(err, domain.ErrOTPUnavailable):
		return "Verification is temporarily unavailable. Please try again."
	case errors.Is(err, domain.ErrPendingRegistrationNotFound):
		return "Your registration could not be found. Please start again."
	case errors.Is(err, domain.ErrInvalidRefreshToken):
		return "Your session has expired. Please sign in again."
	case errors.Is(err, domain.ErrRefreshSessionUnavailable):
		return "Authentication is temporarily unavailable. Please try again."
	case errors.Is(err, authapp.ErrRegistrationUnavailable):
		return "Registration is temporarily unavailable. Please try again."
	case errors.Is(err, domain.ErrAccountSuspended):
		return "Your account has been suspended."
	default:
		return "We could not complete that request. Please try again."
	}
}

func registrationErrorStatus(err error) int {
	switch {
	case errors.Is(err, domain.ErrEmailTaken), errors.Is(err, domain.ErrAccountConflict):
		return http.StatusConflict
	case errors.Is(err, domain.ErrOTPRequestTooSoon):
		return http.StatusTooManyRequests
	case errors.Is(err, domain.ErrOTPUnavailable),
		errors.Is(err, authapp.ErrRegistrationUnavailable),
		errors.Is(err, domain.ErrRefreshSessionUnavailable):
		return http.StatusServiceUnavailable
	case errors.Is(err, domain.ErrInvalidCredentials),
		errors.Is(err, domain.ErrWeakPassword),
		errors.Is(err, domain.ErrInvalidEmail),
		errors.Is(err, domain.ErrInvalidRole),
		errors.Is(err, domain.ErrOTPRequired),
		errors.Is(err, domain.ErrInvalidOTP):
		return http.StatusBadRequest
	default:
		return http.StatusInternalServerError
	}
}

func otpErrorStatus(err error) int {
	switch {
	case errors.Is(err, domain.ErrAccountSuspended):
		return http.StatusForbidden
	case errors.Is(err, domain.ErrEmailTaken), errors.Is(err, domain.ErrAccountConflict):
		return http.StatusConflict
	case errors.Is(err, domain.ErrOTPMaxAttemptsExceeded), errors.Is(err, domain.ErrOTPRequestTooSoon):
		return http.StatusTooManyRequests
	case errors.Is(err, domain.ErrOTPUnavailable), errors.Is(err, domain.ErrRefreshSessionUnavailable):
		return http.StatusServiceUnavailable
	case errors.Is(err, domain.ErrPendingRegistrationNotFound):
		return http.StatusNotFound
	case errors.Is(err, domain.ErrInvalidCredentials),
		errors.Is(err, domain.ErrWeakPassword),
		errors.Is(err, domain.ErrOTPRequired),
		errors.Is(err, domain.ErrInvalidOTP),
		errors.Is(err, domain.ErrInvalidEmail):
		return http.StatusBadRequest
	default:
		return http.StatusInternalServerError
	}
}

func writeOTPError(writer http.ResponseWriter, err error) {
	if errors.Is(err, domain.ErrOTPMaxAttemptsExceeded) {
		writer.Header().Set("Retry-After", "900")
	}
	if errors.Is(err, domain.ErrOTPRequestTooSoon) {
		writer.Header().Set("Retry-After", "60")
	}
	response.Error(writer, otpErrorStatus(err), safeAuthError(err))
}

func authSessionResponse(
	account domain.User,
	tokens authapp.SessionTokens,
	needsVerification bool,
	verified bool,
) SessionResponse {
	return SessionResponse{
		Success: true,
		Data: SessionData{
			User:              NewAccountResponse(account),
			Token:             tokens.AccessToken,
			RefreshToken:      tokens.RefreshToken,
			NeedsVerification: needsVerification,
			Verified:          verified,
		},
	}
}
