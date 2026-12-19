package domain

import "errors"

var (
	ErrGoogleSignInUnavailable = errors.New("google sign-in is unavailable")
	ErrInvalidGoogleToken      = errors.New("google sign-in token is invalid")
	ErrAccountRoleMismatch     = errors.New("account belongs to another app")
	ErrInvalidProfile          = errors.New("account details are invalid")
)

type GoogleIdentity struct {
	Subject       string
	Email         string
	EmailVerified bool
	Name          string
}
