package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const (
	OperatorListLimit = 200
	AuditListLimit    = 200
)

type OperatorStore interface {
	Operators(ctx context.Context, limit int) ([]domain.Operator, error)
	AuditEvents(ctx context.Context, view domain.AuditView, limit int) ([]domain.AuditEvent, error)
	RecordAuditEvent(ctx context.Context, record domain.AuditRecord) error
}

type OperatorService struct {
	store OperatorStore
}

func NewOperatorService(store OperatorStore) *OperatorService {
	return &OperatorService{store: store}
}

func (service *OperatorService) Operators(ctx context.Context) ([]domain.Operator, bool, error) {
	operators, err := service.store.Operators(ctx, OperatorListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list operators: %w", err)
	}
	items, more := trimPage(operators, OperatorListLimit)
	return items, more, nil
}

func (service *OperatorService) AuditEvents(ctx context.Context, view domain.AuditView) ([]domain.AuditEvent, bool, error) {
	events, err := service.store.AuditEvents(ctx, view, AuditListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list audit events: %w", err)
	}
	items, more := trimPage(events, AuditListLimit)
	return items, more, nil
}

func (service *OperatorService) Record(ctx context.Context, record domain.AuditRecord) error {
	if record.ActorID <= 0 || record.Action == "" || record.TargetType == "" || record.RequestID == "" {
		return fmt.Errorf("record audit event: incomplete entry")
	}
	if err := service.store.RecordAuditEvent(ctx, record); err != nil {
		return fmt.Errorf("record audit event: %w", err)
	}
	return nil
}
