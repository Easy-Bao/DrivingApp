package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const SafetyListLimit = 200

type SafetyStore interface {
	ReviewCancellation(ctx context.Context, rideID, adminID int, responsibility, note string) error
	SafetyReports(ctx context.Context, limit int) ([]domain.SafetyReport, error)
	ReviewSafetyReport(ctx context.Context, reportID, adminID int, status, note string, at time.Time) error
	EmergencyStops(ctx context.Context, limit int) ([]domain.EmergencyStop, error)
	ResolveEmergencyStop(ctx context.Context, eventID int64, adminID int, summary string, at time.Time) error
}

type SafetyService struct {
	store SafetyStore
	now   func() time.Time
}

func NewSafetyService(store SafetyStore) *SafetyService {
	return &SafetyService{store: store, now: time.Now}
}

func (service *SafetyService) WithClock(now func() time.Time) *SafetyService {
	service.now = now
	return service
}

func (service *SafetyService) ReviewCancellation(
	ctx context.Context,
	rideID int,
	adminID int,
	rawResponsibility string,
	rawNote string,
) error {
	if service == nil || service.store == nil {
		return fmt.Errorf("review cancellation: %w", errStoreNotConfigured)
	}
	if rideID <= 0 {
		return domain.ErrTripNotFound
	}
	responsibility, note, err := domain.NewCancellationVerdict(rawResponsibility, rawNote)
	if err != nil {
		return err
	}
	if err := service.store.ReviewCancellation(ctx, rideID, adminID, responsibility, note); err != nil {
		return fmt.Errorf("review cancellation: %w", err)
	}
	return nil
}

func (service *SafetyService) SafetyReports(ctx context.Context) ([]domain.SafetyReport, bool, error) {
	if service == nil || service.store == nil {
		return nil, false, fmt.Errorf("list safety reports: %w", errStoreNotConfigured)
	}
	reports, err := service.store.SafetyReports(ctx, SafetyListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list safety reports: %w", err)
	}
	items, more := trimPage(reports, SafetyListLimit)
	return items, more, nil
}

func (service *SafetyService) ReviewSafetyReport(
	ctx context.Context,
	reportID int,
	adminID int,
	rawStatus string,
	rawNote string,
) error {
	if service == nil || service.store == nil {
		return fmt.Errorf("review safety report: %w", errStoreNotConfigured)
	}
	if reportID <= 0 {
		return domain.ErrSafetyReportNotFound
	}
	status, note, err := domain.NewReportDecision(rawStatus, rawNote)
	if err != nil {
		return err
	}
	if err := service.store.ReviewSafetyReport(ctx, reportID, adminID, status, note, service.now().UTC()); err != nil {
		return fmt.Errorf("review safety report: %w", err)
	}
	return nil
}

func (service *SafetyService) EmergencyStops(ctx context.Context) ([]domain.EmergencyStop, bool, error) {
	if service == nil || service.store == nil {
		return nil, false, fmt.Errorf("list emergency stops: %w", errStoreNotConfigured)
	}
	stops, err := service.store.EmergencyStops(ctx, SafetyListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list emergency stops: %w", err)
	}
	items, more := trimPage(stops, SafetyListLimit)
	return items, more, nil
}

func (service *SafetyService) ResolveEmergencyStop(
	ctx context.Context,
	eventID int64,
	adminID int,
	rawSummary string,
) error {
	if service == nil || service.store == nil {
		return fmt.Errorf("resolve emergency stop: %w", errStoreNotConfigured)
	}
	if eventID <= 0 {
		return domain.ErrEmergencyNotFound
	}
	summary, err := domain.NewReviewNote(rawSummary, domain.MaxSafetyNoteLength)
	if err != nil {
		return err
	}
	if err := service.store.ResolveEmergencyStop(ctx, eventID, adminID, summary, service.now().UTC()); err != nil {
		return fmt.Errorf("resolve emergency stop: %w", err)
	}
	return nil
}
