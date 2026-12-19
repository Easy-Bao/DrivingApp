package app_test

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubUserStore struct {
	drivers       []domain.ManagedDriver
	riders        []domain.ManagedRider
	err           error
	gotOnline     time.Time
	gotLimit      int
	suspendCalls  int
	gotRole       domain.ManagedRole
	gotUserID     int
	gotAdminID    int
	gotReason     string
	gotAt         time.Time
	reactivateIDs []int
}

func (stub *stubUserStore) Drivers(_ context.Context, onlineSince time.Time, _ domain.ListQuery, limit int) ([]domain.ManagedDriver, error) {
	stub.gotOnline = onlineSince
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.drivers, nil
}

func (stub *stubUserStore) Riders(_ context.Context, _ domain.ListQuery, limit int) ([]domain.ManagedRider, error) {
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.riders, nil
}

func (stub *stubUserStore) Suspend(_ context.Context, role domain.ManagedRole, userID, adminID int, reason string, at time.Time) error {
	stub.suspendCalls++
	stub.gotRole = role
	stub.gotUserID = userID
	stub.gotAdminID = adminID
	stub.gotReason = reason
	stub.gotAt = at
	return stub.err
}

func (stub *stubUserStore) Reactivate(_ context.Context, role domain.ManagedRole, userID int) error {
	stub.gotRole = role
	stub.reactivateIDs = append(stub.reactivateIDs, userID)
	return stub.err
}

type stubAccessRevoker struct {
	subjects []string
	err      error
}

func (stub *stubAccessRevoker) RevokeSubject(_ context.Context, subject string) error {
	stub.subjects = append(stub.subjects, subject)
	return stub.err
}

func TestUserServiceNilGuards(t *testing.T) {
	t.Parallel()

	services := []*adminapp.UserService{nil, adminapp.NewUserService(nil)}
	for i, service := range services {
		if _, err := service.Drivers(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: Drivers() error = nil, want error", i)
		}
		if _, err := service.Riders(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: Riders() error = nil, want error", i)
		}
		if err := service.Suspend(t.Context(), domain.ManagedDriverRole, 2, 1, "policy"); err == nil {
			t.Fatalf("case %d: Suspend() error = nil, want error", i)
		}
		if err := service.Reactivate(t.Context(), domain.ManagedDriverRole, 2); err == nil {
			t.Fatalf("case %d: Reactivate() error = nil, want error", i)
		}
	}
}

func TestUserServiceDriversAndRiders(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 9, 4, 15, 0, 0, 0, time.UTC)
	drivers := make([]domain.ManagedDriver, adminapp.UserListLimit+1)
	riders := make([]domain.ManagedRider, adminapp.UserListLimit+1)
	for i := range drivers {
		at := now.Add(-time.Duration(i) * time.Minute)
		drivers[i] = domain.ManagedDriver{ID: 400 - i, JoinedAt: at}
		riders[i] = domain.ManagedRider{ID: 600 - i, JoinedAt: at}
	}
	store := &stubUserStore{drivers: drivers, riders: riders}
	service := adminapp.NewUserService(store).WithClock(func() time.Time { return now })

	driverPage, err := service.Drivers(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("Drivers() error = %v", err)
	}
	if !store.gotOnline.Equal(now.Add(-45*time.Second)) || len(driverPage.Items) != adminapp.UserListLimit || !driverPage.HasMore() {
		t.Fatalf("Drivers() online=%v items=%d next=%q", store.gotOnline, len(driverPage.Items), driverPage.NextCursor)
	}

	riderPage, err := service.Riders(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("Riders() error = %v", err)
	}
	if len(riderPage.Items) != adminapp.UserListLimit || !riderPage.HasMore() {
		t.Fatalf("Riders() items=%d next=%q", len(riderPage.Items), riderPage.NextCursor)
	}
}

func TestUserServiceSuspendAndReactivate(t *testing.T) {
	t.Parallel()

	t.Run("rejects invalid role, invalid id, self-suspension, and bad reason", func(t *testing.T) {
		t.Parallel()

		cases := []struct {
			name    string
			role    domain.ManagedRole
			userID  int
			adminID int
			reason  string
			want    error
		}{
			{name: "invalid role", role: domain.ManagedRole("guest"), userID: 2, adminID: 1, reason: "ok", want: domain.ErrUnsupportedManagedAccount},
			{name: "zero user id", role: domain.ManagedDriverRole, userID: 0, adminID: 1, reason: "ok", want: domain.ErrUserNotFound},
			{name: "admin self suspend", role: domain.ManagedAdminRole, userID: 7, adminID: 7, reason: "ok", want: domain.ErrCannotSuspendSelf},
			{name: "blank reason", role: domain.ManagedRiderRole, userID: 5, adminID: 1, reason: "   ", want: domain.ErrSuspensionReasonRequired},
			{name: "overlong reason", role: domain.ManagedRiderRole, userID: 5, adminID: 1, reason: strings.Repeat("x", domain.MaxSuspensionReasonLength+1), want: domain.ErrSuspensionReasonTooLong},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				t.Parallel()

				store := &stubUserStore{}
				revoker := &stubAccessRevoker{}
				service := adminapp.NewUserService(store).WithAccessRevoker(revoker)
				if err := service.Suspend(t.Context(), tc.role, tc.userID, tc.adminID, tc.reason); !errors.Is(err, tc.want) {
					t.Fatalf("Suspend() error = %v, want %v", err, tc.want)
				}
				if store.suspendCalls != 0 || len(revoker.subjects) != 0 {
					t.Fatalf("store calls=%d, revoked=%v; want none", store.suspendCalls, revoker.subjects)
				}
			})
		}
	})

	t.Run("suspends user, revokes subject, and logs revocation failure without failing suspension", func(t *testing.T) {
		t.Parallel()

		manila := time.FixedZone("Asia/Manila", 8*60*60)
		now := time.Date(2026, 9, 4, 21, 0, 0, 0, manila)
		store := &stubUserStore{}
		revoker := &stubAccessRevoker{err: errors.New("redis unreachable")}
		var logBuffer bytes.Buffer
		logger := slog.New(slog.NewTextHandler(&logBuffer, nil))

		service := adminapp.NewUserService(store).
			WithAccessRevoker(revoker).
			WithLogger(logger).
			WithLogger(nil).
			WithClock(func() time.Time { return now })

		if err := service.Suspend(t.Context(), domain.ManagedDriverRole, 23, 2, "  repeated fraud  "); err != nil {
			t.Fatalf("Suspend() error = %v, want nil despite revoker warning", err)
		}
		if store.gotRole != domain.ManagedDriverRole || store.gotUserID != 23 || store.gotAdminID != 2 || store.gotReason != "repeated fraud" {
			t.Fatalf("store received (%q, %d, %d, %q)", store.gotRole, store.gotUserID, store.gotAdminID, store.gotReason)
		}
		if !store.gotAt.Equal(now.UTC()) || store.gotAt.Location() != time.UTC {
			t.Fatalf("suspend timestamp = %v, want %v UTC", store.gotAt, now.UTC())
		}
		if len(revoker.subjects) != 1 || revoker.subjects[0] != "23" {
			t.Fatalf("revoked subjects = %v, want [23]", revoker.subjects)
		}
		if !strings.Contains(logBuffer.String(), "end access of suspended account failed") {
			t.Fatalf("warning log missing revoker failure: %q", logBuffer.String())
		}
	})

	t.Run("does not revoke access when store suspension fails", func(t *testing.T) {
		t.Parallel()

		boom := errors.New("tx failed")
		store := &stubUserStore{err: boom}
		revoker := &stubAccessRevoker{}
		service := adminapp.NewUserService(store).WithAccessRevoker(revoker)
		if err := service.Suspend(t.Context(), domain.ManagedAdminRole, 8, 1, "compromised"); !errors.Is(err, boom) {
			t.Fatalf("Suspend() error = %v, want %v", err, boom)
		}
		if len(revoker.subjects) != 0 {
			t.Fatalf("revoked subjects = %v, want none when store failed", revoker.subjects)
		}
	})

	t.Run("reactivate validates role and id before calling store", func(t *testing.T) {
		t.Parallel()

		store := &stubUserStore{}
		service := adminapp.NewUserService(store)
		if err := service.Reactivate(t.Context(), domain.ManagedRole("unknown"), 5); !errors.Is(err, domain.ErrUnsupportedManagedAccount) {
			t.Fatalf("Reactivate(unknown) error = %v, want ErrUnsupportedManagedAccount", err)
		}
		if err := service.Reactivate(t.Context(), domain.ManagedDriverRole, 0); !errors.Is(err, domain.ErrUserNotFound) {
			t.Fatalf("Reactivate(0) error = %v, want ErrUserNotFound", err)
		}
		if len(store.reactivateIDs) != 0 {
			t.Fatalf("store.Reactivate called for invalid input: %v", store.reactivateIDs)
		}
		if err := service.Reactivate(t.Context(), domain.ManagedDriverRole, 23); err != nil {
			t.Fatalf("Reactivate(23) error = %v", err)
		}
		if len(store.reactivateIDs) != 1 || store.reactivateIDs[0] != 23 {
			t.Fatalf("reactivated ids = %v, want [23]", store.reactivateIDs)
		}
	})
}
