package app

import (
	"context"
	"errors"
	"fmt"
	"net/mail"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type RegisterInput struct {
	Email       string
	Phone       string
	Name        string
	Password    string
	VehicleType string
	PlateNumber string
}

type RegisterService struct {
	repository   UserStore
	tokens       TokenIssuer
	sessions     SessionStore
	hashPassword func(string) (string, error)
}

var ErrRegistrationUnavailable = errors.New("registration is unavailable")

type RegisterDependencies struct {
	Repository   UserStore
	Tokens       TokenIssuer
	Sessions     SessionStore
	HashPassword func(string) (string, error)
}

func NewRegisterService(dependencies RegisterDependencies) *RegisterService {
	hashPassword := dependencies.HashPassword
	if hashPassword == nil {
		hashPassword = security.HashPassword
	}
	return &RegisterService{
		repository:   dependencies.Repository,
		tokens:       dependencies.Tokens,
		sessions:     dependencies.Sessions,
		hashPassword: hashPassword,
	}
}

func (service *RegisterService) Passenger(ctx context.Context, input RegisterInput) (domain.User, string, error) {
	return service.register(ctx, input, domain.Passenger)
}

func (service *RegisterService) Driver(ctx context.Context, input RegisterInput) (domain.User, string, error) {
	return service.register(ctx, input, domain.Driver)
}

func (service *RegisterService) IssueRefreshToken(ctx context.Context, account domain.User) (string, error) {
	if service == nil {
		return "", ErrRegistrationUnavailable
	}
	return IssueRefreshToken(
		ctx,
		service.sessions,
		strconv.Itoa(account.ID),
		account.Role,
	)
}

func (service *RegisterService) PreparePassenger(
	ctx context.Context,
	input RegisterInput,
) (domain.PendingRegistration, error) {
	return service.preparePending(ctx, input, domain.Passenger)
}

func (service *RegisterService) PrepareDriver(
	ctx context.Context,
	input RegisterInput,
) (domain.PendingRegistration, error) {
	return service.preparePending(ctx, input, domain.Driver)
}

func (service *RegisterService) preparePending(
	ctx context.Context,
	input RegisterInput,
	role domain.Role,
) (domain.PendingRegistration, error) {
	if service == nil || service.repository == nil {
		return domain.PendingRegistration{}, ErrRegistrationUnavailable
	}
	normalized, err := normalizeInput(input, role, service.hashPassword)
	if err != nil {
		return domain.PendingRegistration{}, fmt.Errorf("normalize %s registration input: %w", role, err)
	}
	staleUserID := 0
	existing, err := service.repository.FindByEmail(ctx, normalized.Email)
	if err == nil && existing.ID != 0 {
		if !replaceableDriver(existing, role) {
			return domain.PendingRegistration{}, domain.ErrEmailTaken
		}
		staleUserID = existing.ID
	}
	if err != nil && !errors.Is(err, domain.ErrUserNotFound) {
		return domain.PendingRegistration{}, fmt.Errorf("check existing %s account: %w", role, err)
	}
	if checker, ok := service.repository.(RegistrationAvailabilityChecker); ok {
		if staleUserID > 0 {
			hasDocuments, docErr := checker.DriverHasUploadedDocuments(ctx, staleUserID)
			if docErr != nil {
				return domain.PendingRegistration{}, fmt.Errorf("check existing driver documents: %w", docErr)
			}
			if hasDocuments {
				return domain.PendingRegistration{}, domain.ErrAccountConflict
			}
		}
		phoneTaken, phoneErr := checker.PhoneTakenByAnotherUser(ctx, normalized.Phone, staleUserID)
		if phoneErr != nil {
			return domain.PendingRegistration{}, fmt.Errorf("check existing %s phone: %w", role, phoneErr)
		}
		if phoneTaken {
			return domain.PendingRegistration{}, domain.ErrAccountConflict
		}
	}
	return domain.PendingRegistration{
		Email:        normalized.Email,
		Phone:        normalized.Phone,
		Name:         normalized.Name,
		PasswordHash: normalized.PasswordHash,
		Role:         normalized.Role,
		VehicleType:  normalized.VehicleType,
		PlateNumber:  normalized.PlateNumber,
	}, nil
}

func (service *RegisterService) CommitPendingPassenger(
	ctx context.Context,
	pending domain.PendingRegistration,
) (domain.User, string, error) {
	account, _, err := service.prepareCommitPending(ctx, pending, domain.Passenger)
	if err != nil {
		return domain.User{}, "", err
	}
	return service.create(ctx, account)
}

func (service *RegisterService) CommitPendingPassengerSession(
	ctx context.Context,
	pending domain.PendingRegistration,
) (domain.User, SessionTokens, error) {
	return service.CommitPendingSession(ctx, pending, domain.Passenger)
}

func (service *RegisterService) CommitPendingSession(
	ctx context.Context,
	pending domain.PendingRegistration,
	role domain.Role,
) (domain.User, SessionTokens, error) {
	if service == nil || service.repository == nil {
		return domain.User{}, SessionTokens{}, ErrRegistrationUnavailable
	}
	if service.sessions == nil {
		return domain.User{}, SessionTokens{}, domain.ErrRefreshSessionUnavailable
	}
	if service.tokens == nil {
		return domain.User{}, SessionTokens{}, ErrRegistrationUnavailable
	}
	account, staleUserID, err := service.prepareCommitPending(ctx, pending, role)
	if err != nil {
		return domain.User{}, SessionTokens{}, err
	}
	return service.createWithSession(ctx, account, staleUserID)
}

func (service *RegisterService) prepareCommitPending(
	ctx context.Context,
	pending domain.PendingRegistration,
	role domain.Role,
) (domain.User, int, error) {
	if service == nil || service.repository == nil {
		return domain.User{}, 0, ErrRegistrationUnavailable
	}
	invalidRole := pending.Role != role
	missingEmail := pending.Email == ""
	missingPasswordHash := pending.PasswordHash == ""
	missingVehicle := role == domain.Driver &&
		(strings.TrimSpace(pending.VehicleType) == "" || strings.TrimSpace(pending.PlateNumber) == "")
	if invalidRole || missingEmail || missingPasswordHash || missingVehicle {
		return domain.User{}, 0, domain.ErrInvalidCredentials
	}
	staleUserID := 0
	existing, err := service.repository.FindByEmail(ctx, pending.Email)
	if err == nil && existing.ID != 0 {
		if !replaceableDriver(existing, role) {
			return domain.User{}, 0, domain.ErrEmailTaken
		}
		staleUserID = existing.ID
	}
	if err != nil && !errors.Is(err, domain.ErrUserNotFound) {
		return domain.User{}, 0, fmt.Errorf("check existing %s account: %w", role, err)
	}
	return domain.User{
		Email:        pending.Email,
		Phone:        pending.Phone,
		Name:         pending.Name,
		Role:         pending.Role,
		PasswordHash: pending.PasswordHash,
		IsVerified:   role == domain.Passenger,
		VehicleType:  pending.VehicleType,
		PlateNumber:  pending.PlateNumber,
	}, staleUserID, nil
}

func replaceableDriver(existing domain.User, role domain.Role) bool {
	return role == domain.Driver &&
		existing.Role == domain.Driver &&
		!existing.IsVerified &&
		existing.IsActive()
}

func (service *RegisterService) register(
	ctx context.Context,
	input RegisterInput,
	role domain.Role,
) (domain.User, string, error) {
	if service == nil || service.repository == nil {
		return domain.User{}, "", ErrRegistrationUnavailable
	}
	normalized, err := normalizeInput(input, role, service.hashPassword)
	if err != nil {
		return domain.User{}, "", fmt.Errorf("normalize registration input: %w", err)
	}
	existing, err := service.repository.FindByEmail(ctx, normalized.Email)
	if err == nil && existing.ID != 0 {
		return domain.User{}, "", domain.ErrEmailTaken
	}
	if err != nil && !errors.Is(err, domain.ErrUserNotFound) {
		return domain.User{}, "", fmt.Errorf("check existing account: %w", err)
	}
	return service.create(ctx, domain.User{
		Email:        normalized.Email,
		Phone:        normalized.Phone,
		Name:         normalized.Name,
		Role:         normalized.Role,
		PasswordHash: normalized.PasswordHash,
		VehicleType:  normalized.VehicleType,
		PlateNumber:  normalized.PlateNumber,
	})
}

type normalizedRegistration struct {
	Email        string
	Phone        string
	Name         string
	PasswordHash string
	Role         domain.Role
	VehicleType  string
	PlateNumber  string
}

func normalizeInput(
	input RegisterInput,
	role domain.Role,
	hashPassword func(string) (string, error),
) (normalizedRegistration, error) {
	email, validEmail := normalizeValidEmail(input.Email)
	name := strings.TrimSpace(input.Name)
	phone := strings.TrimSpace(input.Phone)
	vehicleType := strings.TrimSpace(input.VehicleType)
	plateNumber := strings.TrimSpace(input.PlateNumber)
	invalidName := name == "" || len([]rune(name)) > 100
	invalidPhone := !_e164Phone.MatchString(phone)
	invalidPassword := len(input.Password) < 8 || len([]byte(input.Password)) > 72
	if !validEmail || invalidName || invalidPhone || invalidPassword {
		return normalizedRegistration{}, domain.ErrInvalidCredentials
	}
	invalidVehicleType := vehicleType == "" || len([]rune(vehicleType)) > 80
	invalidPlateNumber := plateNumber == "" || len([]rune(plateNumber)) > 32
	if role == domain.Driver && (invalidVehicleType || invalidPlateNumber) {
		return normalizedRegistration{}, domain.ErrInvalidCredentials
	}
	passwordHash, err := hashPassword(input.Password)
	if err != nil {
		return normalizedRegistration{}, fmt.Errorf("hash registration password: %w", err)
	}
	return normalizedRegistration{
		Email:        email,
		Phone:        phone,
		Name:         name,
		PasswordHash: passwordHash,
		Role:         role,
		VehicleType:  vehicleType,
		PlateNumber:  plateNumber,
	}, nil
}

func (service *RegisterService) create(ctx context.Context, account domain.User) (domain.User, string, error) {
	if service == nil || service.repository == nil {
		return domain.User{}, "", ErrRegistrationUnavailable
	}
	created, err := service.repository.Create(ctx, account)
	if err != nil {
		return domain.User{}, "", fmt.Errorf("create account: %w", err)
	}
	token, err := IssueToken(service.tokens, strconv.Itoa(created.ID), created.Role)
	if err != nil {
		return domain.User{}, "", fmt.Errorf("issue account token: %w", err)
	}
	return created, token, nil
}

func (service *RegisterService) createWithSession(
	ctx context.Context,
	account domain.User,
	staleUserID int,
) (domain.User, SessionTokens, error) {
	if service == nil || service.repository == nil {
		return domain.User{}, SessionTokens{}, ErrRegistrationUnavailable
	}
	if service.sessions == nil {
		return domain.User{}, SessionTokens{}, domain.ErrRefreshSessionUnavailable
	}
	refreshToken, session, err := NewRefreshSession(0, time.Now().UTC())
	if err != nil {
		return domain.User{}, SessionTokens{}, UnavailableError(err)
	}
	var created domain.User
	if staleUserID > 0 {
		created, err = service.repository.ReplaceUnverifiedDriverWithSession(ctx, staleUserID, account, session)
	} else {
		created, err = service.repository.CreateWithSession(ctx, account, session)
	}
	if err != nil {
		return domain.User{}, SessionTokens{}, fmt.Errorf("create account with session: %w", err)
	}
	accessToken, err := IssueToken(service.tokens, strconv.Itoa(created.ID), created.Role)
	if err != nil {
		return domain.User{}, SessionTokens{}, fmt.Errorf("issue account token: %w", err)
	}
	return created, SessionTokens{AccessToken: accessToken, RefreshToken: refreshToken}, nil
}

var _e164Phone = regexp.MustCompile(`^\+[1-9][0-9]{7,14}$`)

func normalizeValidEmail(raw string) (string, bool) {
	email := strings.ToLower(strings.TrimSpace(raw))
	if email == "" || len(email) > 254 || strings.ContainsAny(email, " \t\r\n") {
		return "", false
	}
	address, err := mail.ParseAddress(email)
	if err != nil || !strings.EqualFold(address.Address, email) {
		return "", false
	}
	localPart, domainPart, hasAt := strings.CutLast(email, "@")
	if !hasAt || localPart == "" || domainPart == "" {
		return "", false
	}
	if !strings.Contains(domainPart, ".") ||
		strings.HasPrefix(domainPart, ".") ||
		strings.HasSuffix(domainPart, ".") ||
		strings.Contains(domainPart, "..") {
		return "", false
	}
	_, topLevelDomain, hasDot := strings.CutLast(domainPart, ".")
	if !hasDot || len(topLevelDomain) < 2 {
		return "", false
	}
	return email, true
}
