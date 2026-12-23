package app_test

import (
	"context"
	"errors"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubSafetyStore struct {
	reports []domain.SafetyReport
	stops   []domain.EmergencyStop
	err     error

	calls             int
	gotLimit          int
	gotRideID         int
	gotReportID       int
	gotEventID        int64
	gotAdminID        int
	gotResponsibility string
	gotStatus         string
	gotNote           string
	gotAt             time.Time
}

func (stub *stubSafetyStore) ReviewCancellation(_ context.Context, rideID, adminID int, responsibility, note string) error {
	stub.calls++
	stub.gotRideID = rideID
	stub.gotAdminID = adminID
	stub.gotResponsibility = responsibility
	stub.gotNote = note
	return stub.err
}

func (stub *stubSafetyStore) SafetyReports(_ context.Context, _ domain.ListQuery, limit int) ([]domain.SafetyReport, error) {
	stub.calls++
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.reports, nil
}

func (stub *stubSafetyStore) ReviewSafetyReport(_ context.Context, reportID, adminID int, status, note string, at time.Time) error {
	stub.calls++
	stub.gotReportID = reportID
	stub.gotAdminID = adminID
	stub.gotStatus = status
	stub.gotNote = note
	stub.gotAt = at
	return stub.err
}

func (stub *stubSafetyStore) EmergencyStops(_ context.Context, _ domain.ListQuery, limit int) ([]domain.EmergencyStop, error) {
	stub.calls++
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.stops, nil
}

func (stub *stubSafetyStore) ResolveEmergencyStop(_ context.Context, eventID int64, adminID int, summary string, at time.Time) error {
	stub.calls++
	stub.gotEventID = eventID
	stub.gotAdminID = adminID
	stub.gotNote = summary
	stub.gotAt = at
	return stub.err
}

func TestSafetyServiceNilGuards(t *testing.T) {
	t.Parallel()

	services := []*adminapp.SafetyService{nil, adminapp.NewSafetyService(nil)}
	for i, service := range services {
		if err := service.ReviewCancellation(t.Context(), 1, 2, "no_fault", "checked"); err == nil {
			t.Fatalf("case %d: ReviewCancellation() error = nil, want error", i)
		}
		if _, err := service.SafetyReports(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: SafetyReports() error = nil, want error", i)
		}
		if err := service.ReviewSafetyReport(t.Context(), 1, 2, "resolved", "checked"); err == nil {
			t.Fatalf("case %d: ReviewSafetyReport() error = nil, want error", i)
		}
		if _, err := service.EmergencyStops(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: EmergencyStops() error = nil, want error", i)
		}
		if err := service.ResolveEmergencyStop(t.Context(), 1, 2, "resolved"); err == nil {
			t.Fatalf("case %d: ResolveEmergencyStop() error = nil, want error", i)
		}
	}
}

func TestSafetyServiceReviewsAndResolutions(t *testing.T) {
	t.Parallel()

	manila := time.FixedZone("Asia/Manila", 8*60*60)
	now := time.Date(2026, 9, 1, 20, 15, 0, 0, manila)

	t.Run("review cancellation validates inputs and normalizes verdict", func(t *testing.T) {
		t.Parallel()

		store := &stubSafetyStore{}
		service := adminapp.NewSafetyService(store)
		if err := service.ReviewCancellation(t.Context(), 0, 1, "no_fault", "ok"); !errors.Is(err, domain.ErrTripNotFound) {
			t.Fatalf("ReviewCancellation(0) error = %v, want ErrTripNotFound", err)
		}
		if err := service.ReviewCancellation(t.Context(), 8, 1, "unknown", "ok"); !errors.Is(err, domain.ErrInvalidResponsibility) {
			t.Fatalf("ReviewCancellation(unknown) error = %v, want ErrInvalidResponsibility", err)
		}
		if err := service.ReviewCancellation(t.Context(), 8, 1, "no_fault", "  "); !errors.Is(err, domain.ErrReviewNoteRequired) {
			t.Fatalf("ReviewCancellation(blank) error = %v, want ErrReviewNoteRequired", err)
		}
		if store.calls != 0 {
			t.Fatalf("store called %d times for invalid inputs, want 0", store.calls)
		}

		if err := service.ReviewCancellation(t.Context(), 8, 3, " Passenger_Fault ", "  no-show confirmed  "); err != nil {
			t.Fatalf("ReviewCancellation() error = %v", err)
		}
		if store.gotRideID != 8 || store.gotAdminID != 3 || store.gotResponsibility != "passenger_fault" || store.gotNote != "no-show confirmed" {
			t.Fatalf("store received (%d, %d, %q, %q)", store.gotRideID, store.gotAdminID, store.gotResponsibility, store.gotNote)
		}
	})

	t.Run("review safety report validates inputs and records UTC timestamp", func(t *testing.T) {
		t.Parallel()

		store := &stubSafetyStore{}
		service := adminapp.NewSafetyService(store).WithClock(func() time.Time { return now })
		if err := service.ReviewSafetyReport(t.Context(), 0, 1, "resolved", "ok"); !errors.Is(err, domain.ErrSafetyReportNotFound) {
			t.Fatalf("ReviewSafetyReport(0) error = %v, want ErrSafetyReportNotFound", err)
		}
		if err := service.ReviewSafetyReport(t.Context(), 4, 1, "closed", "ok"); !errors.Is(err, domain.ErrInvalidReportStatus) {
			t.Fatalf("ReviewSafetyReport(closed) error = %v, want ErrInvalidReportStatus", err)
		}
		if store.calls != 0 {
			t.Fatalf("store called %d times for invalid inputs, want 0", store.calls)
		}

		if err := service.ReviewSafetyReport(t.Context(), 4, 5, " Under_Review ", "  driver contacted  "); err != nil {
			t.Fatalf("ReviewSafetyReport() error = %v", err)
		}
		if store.gotReportID != 4 || store.gotAdminID != 5 || store.gotStatus != "under_review" || store.gotNote != "driver contacted" {
			t.Fatalf("store received (%d, %d, %q, %q)", store.gotReportID, store.gotAdminID, store.gotStatus, store.gotNote)
		}
		if !store.gotAt.Equal(now.UTC()) || store.gotAt.Location() != time.UTC {
			t.Fatalf("timestamp = %v, want %v UTC", store.gotAt, now.UTC())
		}
	})

	t.Run("resolve emergency stop validates id and summary", func(t *testing.T) {
		t.Parallel()

		store := &stubSafetyStore{}
		service := adminapp.NewSafetyService(store).WithClock(func() time.Time { return now })
		if err := service.ResolveEmergencyStop(t.Context(), 0, 1, "ok"); !errors.Is(err, domain.ErrEmergencyNotFound) {
			t.Fatalf("ResolveEmergencyStop(0) error = %v, want ErrEmergencyNotFound", err)
		}
		if err := service.ResolveEmergencyStop(t.Context(), 55, 1, "  "); !errors.Is(err, domain.ErrReviewNoteRequired) {
			t.Fatalf("ResolveEmergencyStop(blank) error = %v, want ErrReviewNoteRequired", err)
		}
		if store.calls != 0 {
			t.Fatalf("store called %d times for invalid inputs, want 0", store.calls)
		}

		if err := service.ResolveEmergencyStop(t.Context(), 55, 6, "  rider safe at destination  "); err != nil {
			t.Fatalf("ResolveEmergencyStop() error = %v", err)
		}
		if store.gotEventID != 55 || store.gotAdminID != 6 || store.gotNote != "rider safe at destination" || !store.gotAt.Equal(now.UTC()) {
			t.Fatalf("store received (%d, %d, %q, %v)", store.gotEventID, store.gotAdminID, store.gotNote, store.gotAt)
		}
	})
}

func TestSafetyServiceListsTrimPages(t *testing.T) {
	t.Parallel()

	reports := make([]domain.SafetyReport, adminapp.SafetyListLimit+1)
	stops := make([]domain.EmergencyStop, adminapp.SafetyListLimit+1)
	store := &stubSafetyStore{reports: reports, stops: stops}
	service := adminapp.NewSafetyService(store)

	gotReports, err := service.SafetyReports(t.Context(), domain.ListQuery{})
	if err != nil || len(gotReports.Items) != adminapp.SafetyListLimit || !gotReports.HasMore() {
		t.Fatalf("SafetyReports() = (%d, more=%v, err=%v)", len(gotReports.Items), gotReports.HasMore(), err)
	}
	gotStops, err := service.EmergencyStops(t.Context(), domain.ListQuery{})
	if err != nil || len(gotStops.Items) != adminapp.SafetyListLimit || !gotStops.HasMore() {
		t.Fatalf("EmergencyStops() = (%d, more=%v, err=%v)", len(gotStops.Items), gotStops.HasMore(), err)
	}
}
