package domain

import "errors"

const MaxOTPVerificationAttempts int64 = 5

var (
	ErrInvalidCredentials          = errors.New("invalid credentials")
	ErrUserNotFound                = errors.New("user not found")
	ErrInvalidRefreshToken         = errors.New("invalid refresh token")
	ErrRefreshSessionUnavailable   = errors.New("refresh session unavailable")
	ErrEmailTaken                  = errors.New("email already registered")
	ErrInvalidEmail                = errors.New("email address is invalid")
	ErrEmailUnchanged              = errors.New("email address is unchanged")
	ErrDriverEmailLocked           = errors.New("verified driver email cannot change")
	ErrEmailChangeStale            = errors.New("email change request is no longer valid")
	ErrPasswordResetStale          = errors.New("password reset request is no longer valid")
	ErrCurrentPasswordIncorrect    = errors.New("current password is incorrect")
	ErrWeakPassword                = errors.New("password must be 8 to 72 bytes and hard to guess")
	ErrPasswordUnchanged           = errors.New("new password matches the current one")
	ErrAccountBusy                 = errors.New("account has a ride or request in progress")
	ErrWalletNotSettled            = errors.New("driver wallet balance is not zero")
	ErrAccountConflict             = errors.New("email or phone already registered")
	ErrInvalidRole                 = errors.New("invalid account role")
	ErrOTPRequired                 = errors.New("otp is required")
	ErrInvalidOTP                  = errors.New("invalid or expired otp")
	ErrOTPMaxAttemptsExceeded      = errors.New("maximum otp verification attempts exceeded")
	ErrOTPUnavailable              = errors.New("otp delivery is unavailable")
	ErrOTPRequestTooSoon           = errors.New("a verification code was requested too recently")
	ErrPendingRegistrationNotFound = errors.New("pending registration not found")
	ErrAccountSuspended            = errors.New("account is suspended")
	ErrVerificationRequired        = errors.New("email verification is required")
)
