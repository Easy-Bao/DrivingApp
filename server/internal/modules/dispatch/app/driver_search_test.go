package app

import (
	"context"
	"errors"
	"maps"
	"math"
	"slices"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
)

type driverSearchStoreStub struct {
	saved   []domain.DriverSearch
	removed []int
	running []domain.DriverSearch
	claimed []int
	gone    int
}

func (stub *driverSearchStoreStub) Save(_ context.Context, search domain.DriverSearch) error {
	stub.saved = append(stub.saved, search)
	return nil
}

func (stub *driverSearchStoreStub) Remove(_ context.Context, passengerID int) error {
	stub.removed = append(stub.removed, passengerID)
	return nil
}

func (stub *driverSearchStoreStub) Running(context.Context, int) ([]domain.DriverSearch, error) {
	return stub.running, nil
}

func (stub *driverSearchStoreStub) Claim(_ context.Context, search domain.DriverSearch) (bool, error) {
	stub.claimed = append(stub.claimed, search.PassengerID)
	return search.PassengerID != stub.gone, nil
}

func newDriverSearchTest(store *driverSearchStoreStub, now time.Time, hasDriver func(latitude float64) (bool, error)) (*DriverSearchService, map[int]string) {
	notified := map[int]string{}
	service := NewDriverSearchService(DriverSearchDependencies{
		Store: store,
		HasDriverNearby: func(_ context.Context, latitude, _ float64) (bool, error) {
			return hasDriver(latitude)
		},
		NotifyDriverFound: func(passengerID int) { notified[passengerID] = "found" },
		NotifyNoDriver:    func(passengerID int) { notified[passengerID] = "none" },
	})
	service.now = func() time.Time { return now }
	return service, notified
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

func TestRunningDriverSearchesTellPassengersTheirResult(t *testing.T) {
	const noDriver, driver, lookupFails = 1.0, 2.0, 3.0
	now := time.Date(2026, 12, 23, 10, 0, 0, 0, time.UTC)
	later := now.Add(10 * time.Second)
	lookupErr := errors.New("lookup failed")
	store := &driverSearchStoreStub{gone: 7, running: []domain.DriverSearch{
		{PassengerID: 1, PickupLatitude: noDriver, EndsAt: now},
		{PassengerID: 2, PickupLatitude: driver, EndsAt: now},
		{PassengerID: 3, PickupLatitude: driver, EndsAt: later},
		{PassengerID: 4, PickupLatitude: noDriver, EndsAt: later},
		{PassengerID: 5, PickupLatitude: lookupFails, EndsAt: now},
		{PassengerID: 6, PickupLatitude: driver, EndsAt: now.Add(-2 * time.Minute)},
		{PassengerID: 7, PickupLatitude: driver, EndsAt: later},
	}}
	service, notified := newDriverSearchTest(store, now, func(latitude float64) (bool, error) {
		if latitude == lookupFails {
			return false, lookupErr
		}
		return latitude == driver, nil
	})

	count, err := service.CheckRunning(t.Context())
	if !errors.Is(err, lookupErr) || count != 3 {
		t.Fatalf("CheckRunning() = %d, %v", count, err)
	}
	if want := map[int]string{1: "none", 2: "found", 3: "found"}; !maps.Equal(notified, want) {
		t.Fatalf("notified = %v, want %v", notified, want)
	}
	if want := []int{1, 2, 3, 6, 7}; !slices.Equal(store.claimed, want) {
		t.Fatalf("claimed = %v, want %v", store.claimed, want)
	}
}
