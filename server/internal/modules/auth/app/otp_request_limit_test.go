package app_test

import (
	"context"
	"errors"
	"testing"

	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
)

// onceLimiter allows the first request per scope and email and refuses the rest.
type onceLimiter struct {
	seen map[string]bool
	err  error
}

func (limiter *onceLimiter) Allow(_ context.Context, scope, email string) (bool, error) {
	if limiter.err != nil {
		return false, limiter.err
	}
	key := scope + "|" + email
	if limiter.seen[key] {
		return false, nil
	}
	limiter.seen[key] = true
	return true, nil
}

func TestCodeRequestsAreSpacedOutForEveryEmail(t *testing.T) {
	cases := map[string]domain.User{
		"unknown email":      {},
		"unverified account": {ID: 3, Email: "rider@example.test", Role: domain.Passenger, AccountStatus: "active"},
	}
	for name, account := range cases {
		t.Run(name, func(t *testing.T) {
			gateway := &otpGateway{}
			service := authapp.NewOTPService(
				authapp.OTPDependencies{
					Users:    &otpRepository{account: account},
					Store:    &otpMemoryStore{values: map[string]string{}},
					Gateway:  gateway,
					Tokens:   otpIssuer{},
					Sessions: newTestRefreshSessionStore(),
				},
				authapp.WithRequestLimiter(&onceLimiter{seen: map[string]bool{}}),
			)

			if err := service.RequestVerification(t.Context(), "rider@example.test"); err != nil {
				t.Fatalf("first request: %v", err)
			}
			err := service.RequestVerification(t.Context(), " RIDER@example.test ")
			if !errors.Is(err, domain.ErrOTPRequestTooSoon) {
				t.Fatalf("second request error = %v, want ErrOTPRequestTooSoon", err)
			}
		})
	}
}

func TestPasswordResetRequestsAreSpacedOutPerRole(t *testing.T) {
	gateway := &otpGateway{}
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    &otpRepository{},
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: newTestRefreshSessionStore(),
		},
		authapp.WithRequestLimiter(&onceLimiter{seen: map[string]bool{}}),
	)
	email := "someone@example.test"

	if err := service.RequestPasswordResetForRole(t.Context(), email, domain.Passenger); err != nil {
		t.Fatalf("first passenger reset: %v", err)
	}
	if err := service.RequestPasswordResetForRole(t.Context(), email, domain.Passenger); !errors.Is(err, domain.ErrOTPRequestTooSoon) {
		t.Fatalf("second passenger reset error = %v, want ErrOTPRequestTooSoon", err)
	}
	if err := service.RequestPasswordResetForRole(t.Context(), email, domain.Driver); err != nil {
		t.Fatalf("driver reset after passenger reset: %v", err)
	}
}

func TestCodeRequestsFailClosedWhenSpacingCannotBeChecked(t *testing.T) {
	gateway := &otpGateway{}
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users: &otpRepository{account: domain.User{
				ID: 3, Email: "rider@example.test", Role: domain.Passenger, AccountStatus: "active",
			}},
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: newTestRefreshSessionStore(),
		},
		authapp.WithRequestLimiter(&onceLimiter{err: errors.New("redis down")}),
	)

	err := service.RequestVerification(t.Context(), "rider@example.test")

	if !errors.Is(err, domain.ErrOTPUnavailable) {
		t.Fatalf("error = %v, want ErrOTPUnavailable", err)
	}
	if gateway.sent != "" {
		t.Fatal("a code was sent without checking the spacing")
	}
}

// pendingCheckingGateway records whether the registration was already saved
// when its code was sent.
type pendingCheckingGateway struct {
	pending     *pendingRegistrationStore
	savedAtSend bool
	sendCalled  bool
}

func (gateway *pendingCheckingGateway) Send(ctx context.Context, email, _ string) error {
	gateway.sendCalled = true
	_, err := gateway.pending.Get(ctx, email)
	gateway.savedAtSend = err == nil
	return nil
}

func TestRegistrationIsSavedBeforeItsCodeIsSent(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	gateway := &pendingCheckingGateway{pending: pending}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  gateway,
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	if _, err := service.RegisterPassenger(t.Context(), authapp.RegisterInput{
		Email: "new@example.test", Phone: "+639171234500", Name: "New", Password: "new-password",
	}); err != nil {
		t.Fatalf("register: %v", err)
	}

	if !gateway.sendCalled || !gateway.savedAtSend {
		t.Fatalf("send called %t, registration saved at send %t; want both", gateway.sendCalled, gateway.savedAtSend)
	}
}

func TestFailedFirstRegistrationLeavesNothingPending(t *testing.T) {
	repository := newPendingUserRepository()
	pending := &pendingRegistrationStore{}
	sessions := newTestRefreshSessionStore()
	register := newTestRegisterService(authapp.RegisterDependencies{
		Repository: repository,
		Tokens:     otpIssuer{},
		Sessions:   sessions,
	})
	service := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:    repository,
			Store:    &otpMemoryStore{values: map[string]string{}},
			Gateway:  &failingOTPGateway{err: errors.New("queue full")},
			Tokens:   otpIssuer{},
			Sessions: sessions,
		},
		authapp.WithPendingRegistration(pending, register),
	)

	_, err := service.RegisterPassenger(t.Context(), authapp.RegisterInput{
		Email: "new@example.test", Phone: "+639171234500", Name: "New", Password: "new-password",
	})

	if !errors.Is(err, domain.ErrOTPUnavailable) {
		t.Fatalf("error = %v, want ErrOTPUnavailable", err)
	}
	if _, err := pending.Get(t.Context(), "new@example.test"); !errors.Is(err, domain.ErrPendingRegistrationNotFound) {
		t.Fatalf("pending after failed send = %v, want not found", err)
	}
}
