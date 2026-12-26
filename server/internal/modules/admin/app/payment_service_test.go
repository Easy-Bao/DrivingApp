package app_test

import (
	"context"
	"errors"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubPaymentStore struct {
	earnings []domain.DriverEarnings
	err      error
	gotLimit int
}

func (stub *stubPaymentStore) DriverEarnings(_ context.Context, _ domain.ListQuery, limit int) ([]domain.DriverEarnings, error) {
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.earnings, nil
}

func TestPaymentServiceNilGuards(t *testing.T) {
	t.Parallel()

	services := []*adminapp.PaymentService{nil, adminapp.NewPaymentService(nil)}
	for i, service := range services {
		if _, err := service.DriverEarnings(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: DriverEarnings() error = nil, want error", i)
		}
	}
}

func TestPaymentServiceDriverEarnings(t *testing.T) {
	t.Parallel()

	earnings := make([]domain.DriverEarnings, adminapp.PaymentListLimit+1)
	for i := range earnings {
		earnings[i] = domain.DriverEarnings{DriverID: i + 1}
	}
	store := &stubPaymentStore{earnings: earnings}
	page, err := adminapp.NewPaymentService(store).DriverEarnings(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("DriverEarnings() error = %v", err)
	}
	if len(page.Items) != adminapp.PaymentListLimit || !page.HasMore() || store.gotLimit != adminapp.PaymentListLimit+1 {
		t.Fatalf("DriverEarnings() = (%d items, next=%q, limit=%d)", len(page.Items), page.NextCursor, store.gotLimit)
	}

	boom := errors.New("read failed")
	if _, err := adminapp.NewPaymentService(&stubPaymentStore{err: boom}).DriverEarnings(t.Context(), domain.ListQuery{}); !errors.Is(err, boom) {
		t.Fatalf("DriverEarnings() error = %v, want %v", err, boom)
	}
}
