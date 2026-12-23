package app

import (
	"context"
	"errors"
	"math"
	"slices"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
)

type driverSearchStoreStub struct {
	saved   []domain.DriverSearch
	removed []int
	ended   []domain.DriverSearch
}

func (stub *driverSearchStoreStub) Save(_ context.Context, search domain.DriverSearch) error {
	stub.saved = append(stub.saved, search)
	return nil
}

func (stub *driverSearchStoreStub) Remove(_ context.Context, passengerID int) error {
	stub.removed = append(stub.removed, passengerID)
	return nil
}

func (stub *driverSearchStoreStub) TakeEnded(context.Context, time.Time, int) ([]domain.DriverSearch, error) {
	return stub.ended, nil
}

func newDriverSearchTest(store *driverSearchStoreStub, now time.Time, hasDriver func(latitude float64) (bool, error)) (*DriverSearchService, *[]int) {
	notified := []int{}
	service := NewDriverSearchService(DriverSearchDependencies{
		Store: store,
		HasDriverNearby: func(_ context.Context, latitude, _ float64) (bool, error) {
			return hasDriver(latitude)
		},
		NotifyNoDriver: func(passengerID int) { notified = append(notified, passengerID) },
	})
	service.now = func() time.Time { return now }
	return service, &notified
}

func TestContinuedDriverSearchEndsAfterTheSearchTime(t *testing.T) {
	now := time.Date(2026, 12, 23, 10, 0, 0, 0, time.UTC)
	store := &driverSearchStoreStub{}
	service, _ := newDriverSearchTest(store, now, func(float64) (bool, error) { return false, nil })

	if err := service.Continue(t.Context(), 3, 7.8, 123.4); err != nil {
		t.Fatal(err)
	}
	want := domain.DriverSearch{PassengerID: 3, PickupLatitude: 7.8, PickupLongitude: 123.4, EndsAt: now.Add(15 * time.Second)}
	if !slices.Equal(store.saved, []domain.DriverSearch{want}) {
		t.Fatalf("saved = %+v, want %+v", store.saved, want)
	}
	for _, latitude := range []float64{91, math.NaN()} {
		if err := service.Continue(t.Context(), 3, latitude, 123.4); !errors.Is(err, domain.ErrInvalidDriverSearch) {
			t.Fatalf("Continue(%v) error = %v", latitude, err)
		}
	}
	if err := service.Stop(t.Context(), 3); err != nil || !slices.Equal(store.removed, []int{3}) {
		t.Fatalf("Stop() error = %v, removed = %v", err, store.removed)
	}
}

func TestEndedDriverSearchOnlyTellsPassengersWithoutADriver(t *testing.T) {
	now := time.Date(2026, 12, 23, 10, 0, 0, 0, time.UTC)
	lookupErr := errors.New("lookup failed")
	store := &driverSearchStoreStub{ended: []domain.DriverSearch{
		{PassengerID: 1, PickupLatitude: 1, EndsAt: now},
		{PassengerID: 2, PickupLatitude: 2, EndsAt: now},
		{PassengerID: 3, PickupLatitude: 3, EndsAt: now},
		{PassengerID: 4, PickupLatitude: 1, EndsAt: now.Add(-2 * time.Minute)},
		{PassengerID: 5, PickupLatitude: 1, EndsAt: now},
	}}
	service, notified := newDriverSearchTest(store, now, func(latitude float64) (bool, error) {
		if latitude == 3 {
			return false, lookupErr
		}
		return latitude == 2, nil
	})

	count, err := service.FinishEnded(t.Context())
	if !errors.Is(err, lookupErr) || count != 2 || !slices.Equal(*notified, []int{1, 5}) {
		t.Fatalf("FinishEnded() = %d, %v; notified = %v", count, err, *notified)
	}
}
