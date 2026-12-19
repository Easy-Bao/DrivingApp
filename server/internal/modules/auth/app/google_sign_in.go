package app

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

type GoogleTokenVerifier interface {
	Verify(ctx context.Context, idToken string) (domain.GoogleIdentity, error)
}

type GoogleSignInInput struct {
	IDToken     string
	Role        domain.Role
	Name        string
	Phone       string
	VehicleType string
	PlateNumber string
}

type GoogleSignInResult struct {
	Account      domain.User
	Tokens       SessionTokens
	NeedsProfile bool
	Email        string
	Name         string
}

type GoogleSignInService struct {
	verifier GoogleTokenVerifier
	users    VerifiedUserStore
	tokens   TokenIssuer
	sessions SessionStore
}

type GoogleSignInDependencies struct {
	Verifier GoogleTokenVerifier
	Users    VerifiedUserStore
	Tokens   TokenIssuer
	Sessions SessionStore
}

func NewGoogleSignInService(dependencies GoogleSignInDependencies) *GoogleSignInService {
	return &GoogleSignInService{
		verifier: dependencies.Verifier,
		users:    dependencies.Users,
		tokens:   dependencies.Tokens,
		sessions: dependencies.Sessions,
	}
}

func (service *GoogleSignInService) SignIn(ctx context.Context, input GoogleSignInInput) (GoogleSignInResult, error) {
	if service == nil || service.verifier == nil || service.users == nil || service.tokens == nil || service.sessions == nil {
		return GoogleSignInResult{}, domain.ErrGoogleSignInUnavailable
	}
	if input.Role != domain.Passenger && input.Role != domain.Driver {
		return GoogleSignInResult{}, domain.ErrInvalidRole
	}
	identity, err := service.verifier.Verify(ctx, input.IDToken)
	if err != nil {
		return GoogleSignInResult{}, err
	}
	email, validEmail := normalizeValidEmail(identity.Email)
	if !identity.EmailVerified || !validEmail {
		return GoogleSignInResult{}, domain.ErrInvalidGoogleToken
	}
	existing, err := service.users.FindByEmail(ctx, email)
	switch {
	case err == nil && existing.ID != 0:
		return service.signInExisting(ctx, existing, input.Role)
	case err != nil && !errors.Is(err, domain.ErrUserNotFound):
		return GoogleSignInResult{}, fmt.Errorf("find google account: %w", err)
	}
	if strings.TrimSpace(input.Phone) == "" {
		return GoogleSignInResult{NeedsProfile: true, Email: email, Name: identity.Name}, nil
	}
	return service.createAccount(ctx, email, identity, input)
}

func (service *GoogleSignInService) signInExisting(
	ctx context.Context,
	account domain.User,
	role domain.Role,
) (GoogleSignInResult, error) {
	if account.Role != role {
		return GoogleSignInResult{}, domain.ErrAccountRoleMismatch
	}
	if !account.IsActive() {
		return GoogleSignInResult{}, domain.ErrAccountSuspended
	}
	if account.Role == domain.Passenger && !account.IsVerified {
		if err := service.users.MarkVerified(ctx, account.ID); err != nil {
			return GoogleSignInResult{}, fmt.Errorf("verify google passenger: %w", err)
		}
		account.IsVerified = true
	}
	tokens, err := IssueSessionTokens(ctx, service.sessions, service.tokens, strconv.Itoa(account.ID), account.Role)
	if err != nil {
		return GoogleSignInResult{}, fmt.Errorf("issue google session: %w", err)
	}
	return GoogleSignInResult{Account: account, Tokens: tokens}, nil
}

func (service *GoogleSignInService) createAccount(
	ctx context.Context,
	email string,
	identity domain.GoogleIdentity,
	input GoogleSignInInput,
) (GoogleSignInResult, error) {
	name := strings.TrimSpace(input.Name)
	if name == "" {
		name = identity.Name
	}
	phone := strings.TrimSpace(input.Phone)
	vehicleType := strings.TrimSpace(input.VehicleType)
	plateNumber := strings.TrimSpace(input.PlateNumber)
	invalidName := name == "" || len([]rune(name)) > 100
	invalidPhone := !_e164Phone.MatchString(phone)
	invalidVehicle := input.Role == domain.Driver &&
		(vehicleType == "" || len([]rune(vehicleType)) > 80 || plateNumber == "" || len([]rune(plateNumber)) > 32)
	if invalidName || invalidPhone || invalidVehicle {
		return GoogleSignInResult{}, domain.ErrInvalidProfile
	}
	if checker, ok := service.users.(RegistrationAvailabilityChecker); ok {
		taken, err := checker.PhoneTakenByAnotherUser(ctx, phone, 0)
		if err != nil {
			return GoogleSignInResult{}, fmt.Errorf("check google account phone: %w", err)
		}
		if taken {
			return GoogleSignInResult{}, domain.ErrAccountConflict
		}
	}
	account := domain.User{
		Email:      email,
		Phone:      phone,
		Name:       name,
		Role:       input.Role,
		IsVerified: input.Role == domain.Passenger,
	}
	if input.Role == domain.Driver {
		account.VehicleType = vehicleType
		account.PlateNumber = plateNumber
	}
	refreshToken, session, err := NewRefreshSession(0, time.Now().UTC())
	if err != nil {
		return GoogleSignInResult{}, UnavailableError(err)
	}
	created, err := service.users.CreateWithSession(ctx, account, session)
	if err != nil {
		return GoogleSignInResult{}, fmt.Errorf("create google account: %w", err)
	}
	accessToken, err := IssueToken(service.tokens, strconv.Itoa(created.ID), created.Role)
	if err != nil {
		return GoogleSignInResult{}, fmt.Errorf("issue google account token: %w", err)
	}
	return GoogleSignInResult{
		Account: created,
		Tokens:  SessionTokens{AccessToken: accessToken, RefreshToken: refreshToken},
	}, nil
}
