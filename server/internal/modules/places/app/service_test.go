package app_test

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	locationapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/places/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/places/domain"
)

type providerStub struct{}

func newLocationService(
	provider locationapp.Provider,
	options ...locationapp.Option,
) *locationapp.Service {
	return locationapp.NewService(
		locationapp.Dependencies{Provider: provider},
		options...,
	)
}

func (providerStub) Search(context.Context, string, domain.Coordinates) ([]domain.Place, error) {
	return []domain.Place{{Name: "Pagadian City"}}, nil
}
func (providerStub) Nearby(context.Context, domain.Coordinates, int) ([]domain.Place, error) {
	return []domain.Place{{Name: "Nearby Place"}}, nil
}

type cacheStub struct {
	mu     sync.Mutex
	values map[string]any
}

func (cache *cacheStub) GetPlaces(_ context.Context, key string) ([]domain.Place, error) {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	value, ok := cache.values[key]
	if !ok {
		return nil, context.Canceled
	}
	places, ok := value.([]domain.Place)
	if !ok {
		return nil, context.Canceled
	}
	return places, nil
}

func (cache *cacheStub) SetPlaces(_ context.Context, key string, places []domain.Place) error {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	cache.values[key] = places
	return nil
}

func (cache *cacheStub) GetPlace(_ context.Context, key string) (*domain.Place, error) {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	value, ok := cache.values[key]
	if !ok {
		return nil, context.Canceled
	}
	place, ok := value.(*domain.Place)
	if !ok {
		return nil, context.Canceled
	}
	return place, nil
}

func (cache *cacheStub) SetPlace(_ context.Context, key string, place *domain.Place) error {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	cache.values[key] = place
	return nil
}

func (cache *cacheStub) GetMatrix(_ context.Context, key string) (*domain.Matrix, error) {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	value, ok := cache.values[key]
	if !ok {
		return nil, context.Canceled
	}
	matrix, ok := value.(*domain.Matrix)
	if !ok {
		return nil, context.Canceled
	}
	return matrix, nil
}

func (cache *cacheStub) SetMatrix(_ context.Context, key string, matrix *domain.Matrix) error {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	cache.values[key] = matrix
	return nil
}

func (cache *cacheStub) GetRoute(_ context.Context, key string) (*domain.Route, error) {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	route, ok := cache.values[key].(*domain.Route)
	if !ok {
		return nil, context.Canceled
	}
	return route, nil
}

func (cache *cacheStub) SetRoute(_ context.Context, key string, route *domain.Route) error {
	cache.mu.Lock()
	defer cache.mu.Unlock()
	cache.values[key] = route
	return nil
}

func (providerStub) ReverseGeocode(context.Context, domain.Coordinates) (*domain.Place, error) {
	return &domain.Place{Name: "Pagadian City"}, nil
}

func (providerStub) Route(
	context.Context,
	domain.Coordinates,
	domain.Coordinates,
	domain.RouteOptions,
) (*domain.Route, error) {
	return &domain.Route{DistanceKm: 1}, nil
}

func (providerStub) Matrix(context.Context, domain.Coordinates, []domain.Coordinates) (*domain.Matrix, error) {
	return &domain.Matrix{DistancesKm: []float64{1}, DurationsMin: []float64{2}}, nil
}

type routeProviderSpy struct {
	providerStub
	options domain.RouteOptions
	calls   int
}

type mutableProvider struct {
	places []domain.Place
	place  *domain.Place
	route  *domain.Route
	matrix *domain.Matrix
}

func (provider *mutableProvider) Search(context.Context, string, domain.Coordinates) ([]domain.Place, error) {
	return provider.places, nil
}

func (provider *mutableProvider) Nearby(context.Context, domain.Coordinates, int) ([]domain.Place, error) {
	return provider.places, nil
}

func (provider *mutableProvider) ReverseGeocode(context.Context, domain.Coordinates) (*domain.Place, error) {
	return provider.place, nil
}

func (provider *mutableProvider) Route(
	context.Context,
	domain.Coordinates,
	domain.Coordinates,
	domain.RouteOptions,
) (*domain.Route, error) {
	return provider.route, nil
}

func (provider *mutableProvider) Matrix(
	_ context.Context,
	_ domain.Coordinates,
	destinations []domain.Coordinates,
) (*domain.Matrix, error) {
	if len(destinations) > 0 {
		destinations[0].Latitude = 99
	}
	return provider.matrix, nil
}

func (provider *routeProviderSpy) Route(
	_ context.Context,
	_ domain.Coordinates,
	_ domain.Coordinates,
	options domain.RouteOptions,
) (*domain.Route, error) {
	provider.calls++
	provider.options = options
	return &domain.Route{DistanceKm: 1}, nil
}

func TestServiceRejectsEmptySearch(t *testing.T) {
	service := newLocationService(providerStub{})
	_, err := service.Search(context.Background(), "  ", domain.Coordinates{})
	if !errors.Is(err, locationapp.ErrEmptySearch) {
		t.Fatalf("expected ErrEmptySearch, got %v", err)
	}
}

func TestServiceDelegatesSearch(t *testing.T) {
	service := newLocationService(providerStub{})
	places, err := service.Search(context.Background(), "Pagadian", domain.Coordinates{})
	if err != nil {
		t.Fatalf("search failed: %v", err)
	}
	if len(places) != 1 || places[0].Name != "Pagadian City" {
		t.Fatalf("unexpected places: %#v", places)
	}
}

func TestServiceSupportsNearbyPlacesAndCaching(t *testing.T) {
	cache := &cacheStub{values: map[string]any{}}
	service := newLocationService(providerStub{}, locationapp.WithCache(cache))
	places, err := service.Nearby(context.Background(), domain.Coordinates{Latitude: 7.8, Longitude: 123.4}, 1)
	if err != nil || len(places) != 1 || places[0].Name != "Nearby Place" {
		t.Fatalf("nearby places = %#v, %v", places, err)
	}
	places, err = service.Nearby(context.Background(), domain.Coordinates{Latitude: 7.8, Longitude: 123.4}, 1)
	if err != nil || len(places) != 1 {
		t.Fatalf("cached nearby places = %#v, %v", places, err)
	}
}

func TestServiceRejectsUnboundedSearchAndInvalidRouteCoordinates(t *testing.T) {
	service := newLocationService(providerStub{})
	_, err := service.Search(
		context.Background(),
		strings.Repeat("x", 257),
		domain.Coordinates{},
	)
	if !errors.Is(err, locationapp.ErrSearchTooLong) {
		t.Fatalf("long search error = %v, want %v", err, locationapp.ErrSearchTooLong)
	}
	if _, err := service.Route(
		context.Background(),
		domain.Coordinates{Latitude: 91, Longitude: 123},
		domain.Coordinates{Latitude: 7, Longitude: 123},
		domain.RouteOptions{},
	); !errors.Is(err, locationapp.ErrInvalidCoordinates) {
		t.Fatalf("invalid route error = %v, want %v", err, locationapp.ErrInvalidCoordinates)
	}
}

func TestServiceOwnsRouteOptionValidationAndNormalization(t *testing.T) {
	provider := &routeProviderSpy{}
	service := newLocationService(provider)
	origin := domain.Coordinates{Latitude: 7.8, Longitude: 123.4}
	destination := domain.Coordinates{Latitude: 7.9, Longitude: 123.5}

	if _, err := service.Route(context.Background(), origin, destination, domain.RouteOptions{}); err != nil {
		t.Fatalf("route failed: %v", err)
	}
	invalidPreference := provider.options.Preference != domain.RoutePreferenceFastest
	invalidProfile := provider.options.Profile != domain.RouteProfileDriving
	if invalidPreference || invalidProfile {
		t.Fatalf("provider received unnormalized options: %#v", provider.options)
	}

	_, err := service.Route(context.Background(), origin, destination, domain.RouteOptions{Profile: "walking"})
	if !errors.Is(err, locationapp.ErrInvalidRouteOptions) {
		t.Fatalf("invalid options error = %v, want %v", err, locationapp.ErrInvalidRouteOptions)
	}
	if provider.calls != 1 {
		t.Fatalf("provider calls = %d, want 1", provider.calls)
	}
}

func TestServiceCopiesProviderValuesAtTheApplicationBoundary(t *testing.T) {
	provider := &mutableProvider{
		places: []domain.Place{{Name: "City", Context: map[string]string{"kind": "city"}}},
		place:  &domain.Place{Name: "Reverse", Context: map[string]string{"kind": "reverse"}},
		route:  &domain.Route{Polyline: [][]float64{{1, 2}}},
		matrix: &domain.Matrix{DistancesKm: []float64{1}, DurationsMin: []float64{2}},
	}
	service := newLocationService(
		provider,
		locationapp.WithCache(&cacheStub{values: map[string]any{}}),
	)

	places, err := service.Search(context.Background(), "City", domain.Coordinates{})
	if err != nil {
		t.Fatalf("Search() error = %v", err)
	}
	places[0].Context["kind"] = "caller"
	places[0].Context["caller"] = "mutated"
	cachedPlaces, err := service.Search(context.Background(), "City", domain.Coordinates{})
	if err != nil {
		t.Fatalf("cached Search() error = %v", err)
	}
	if cachedPlaces[0].Context["kind"] != "city" || cachedPlaces[0].Context["caller"] != "" {
		t.Fatalf("cached place was mutated through caller data: %#v", cachedPlaces)
	}

	reverse, err := service.ReverseGeocode(context.Background(), domain.Coordinates{})
	if err != nil {
		t.Fatalf("ReverseGeocode() error = %v", err)
	}
	reverse.Context["kind"] = "caller"
	if provider.place.Context["kind"] != "reverse" {
		t.Fatalf("provider place was mutated through caller data: %#v", provider.place)
	}

	route, err := service.Route(
		context.Background(),
		domain.Coordinates{},
		domain.Coordinates{},
		domain.RouteOptions{},
	)
	if err != nil {
		t.Fatalf("Route() error = %v", err)
	}
	route.Polyline[0][0] = 99
	if provider.route.Polyline[0][0] != 1 {
		t.Fatalf("provider route was mutated through caller data: %#v", provider.route)
	}

	destinations := []domain.Coordinates{{Latitude: 1, Longitude: 2}}
	matrix, err := service.Matrix(context.Background(), domain.Coordinates{}, destinations)
	if err != nil {
		t.Fatalf("Matrix() error = %v", err)
	}
	matrix.DistancesKm[0] = 99
	if provider.matrix.DistancesKm[0] != 1 {
		t.Fatalf("provider matrix was mutated through caller data: %#v", provider.matrix)
	}
	if destinations[0].Latitude != 1 {
		t.Fatalf("provider changed caller destinations: %#v", destinations)
	}
}

type searchCountProvider struct {
	providerStub
	calls int
}

func (provider *searchCountProvider) Search(context.Context, string, domain.Coordinates) ([]domain.Place, error) {
	provider.calls++
	return []domain.Place{{Name: "Pagadian City"}}, nil
}

func TestServiceNormalizesSearchCacheKeyCaseAndWhitespace(t *testing.T) {
	provider := &searchCountProvider{}
	service := newLocationService(provider, locationapp.WithCache(&cacheStub{values: map[string]any{}}))
	origin := domain.Coordinates{Latitude: 7.8282, Longitude: 123.4361}

	if _, err := service.Search(context.Background(), "  Pagadian   City ", origin); err != nil {
		t.Fatalf("first Search() error = %v", err)
	}
	if _, err := service.Search(context.Background(), "pagadian city", origin); err != nil {
		t.Fatalf("second Search() error = %v", err)
	}
	if provider.calls != 1 {
		t.Fatalf("provider.Search calls = %d, want 1", provider.calls)
	}
}

type blockingRouteProvider struct {
	providerStub
	calls   atomic.Int32
	release chan struct{}
}

func (provider *blockingRouteProvider) Route(
	ctx context.Context,
	origin domain.Coordinates,
	destination domain.Coordinates,
	_ domain.RouteOptions,
) (*domain.Route, error) {
	provider.calls.Add(1)
	select {
	case <-provider.release:
	case <-ctx.Done():
		return nil, ctx.Err()
	}
	return &domain.Route{Origin: origin, Destination: destination, DistanceKm: 4.2, Polyline: [][]float64{{1, 2}}}, nil
}

func TestServiceSharesOneProviderCallAcrossConcurrentRouteMisses(t *testing.T) {
	provider := &blockingRouteProvider{release: make(chan struct{})}
	service := locationapp.NewService(locationapp.Dependencies{Provider: provider}, locationapp.WithCache(&cacheStub{values: map[string]any{}}))
	origin := domain.Coordinates{Latitude: 7.8257, Longitude: 123.4370}
	destination := domain.Coordinates{Latitude: 7.8400, Longitude: 123.4500}

	cancelledCtx, cancelFirst := context.WithCancel(context.Background())
	firstDone := make(chan error, 1)
	go func() {
		_, err := service.Route(cancelledCtx, origin, destination, domain.RouteOptions{})
		firstDone <- err
	}()
	for provider.calls.Load() == 0 {
		time.Sleep(time.Millisecond)
	}
	var group sync.WaitGroup
	errs := make(chan error, 20)
	for range 20 {
		group.Go(func() {
			route, err := service.Route(context.Background(), origin, destination, domain.RouteOptions{})
			if err == nil && route.DistanceKm != 4.2 {
				err = fmt.Errorf("distance = %v", route.DistanceKm)
			}
			errs <- err
		})
	}
	cancelFirst()
	if err := <-firstDone; !errors.Is(err, context.Canceled) {
		t.Fatalf("cancelled caller error = %v, want context.Canceled", err)
	}
	time.Sleep(10 * time.Millisecond)
	close(provider.release)
	group.Wait()
	close(errs)
	for err := range errs {
		if err != nil {
			t.Fatalf("shared route error = %v", err)
		}
	}
	if calls := provider.calls.Load(); calls != 1 {
		t.Fatalf("provider calls = %d, want 1", calls)
	}

	jittered := domain.Coordinates{Latitude: origin.Latitude + 0.00002, Longitude: origin.Longitude - 0.00002}
	route, err := service.Route(context.Background(), jittered, destination, domain.RouteOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if calls := provider.calls.Load(); calls != 1 {
		t.Fatalf("provider calls after a jittered request = %d, want 1", calls)
	}
	if route.Origin != jittered || route.Destination != destination {
		t.Fatalf("cached route endpoints = %+v -> %+v, want the caller's own", route.Origin, route.Destination)
	}
}
