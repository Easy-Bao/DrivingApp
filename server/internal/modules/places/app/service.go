package app

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"maps"
	"slices"
	"strings"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/places/domain"
	"golang.org/x/sync/singleflight"
)

var (
	ErrEmptySearch         = errors.New("location search query is empty")
	ErrSearchTooLong       = errors.New("location search query is too long")
	ErrInvalidCoordinates  = errors.New("location coordinates are invalid")
	ErrInvalidNearbyPage   = errors.New("location page is invalid")
	ErrInvalidRouteOptions = errors.New("location route options are invalid")
	ErrInvalidMatrix       = errors.New("location matrix request is invalid")
	ErrProviderUnavailable = errors.New("location provider is unavailable")
)

const (
	_maxSearchQueryBytes   = 256
	_maxNearbyPage         = 100
	_maxMatrixDestinations = 10
)

type Service struct {
	provider Provider
	cache    Cache
	logger   *slog.Logger
	// flights lets concurrent cache misses for one key share a single
	// provider call instead of each paying for it.
	flights singleflight.Group
}

type Option func(*Service)

type Dependencies struct {
	Provider Provider
}

func WithCache(cache Cache) Option {
	return func(service *Service) {
		service.cache = cache
	}
}

func NewService(
	dependencies Dependencies,
	options ...Option,
) *Service {
	service := &Service{provider: dependencies.Provider, logger: slog.Default()}
	for _, option := range options {
		if option != nil {
			option(service)
		}
	}
	return service
}

func (service *Service) WithLogger(logger *slog.Logger) *Service {
	if service != nil && logger != nil {
		service.logger = logger
	}
	return service
}

func (service *Service) Search(
	ctx context.Context,
	query string,
	origin domain.Coordinates,
) ([]domain.Place, error) {
	query = strings.TrimSpace(query)
	if query == "" {
		return nil, ErrEmptySearch
	}
	if len(query) > _maxSearchQueryBytes {
		return nil, ErrSearchTooLong
	}
	if !origin.Valid() {
		return nil, ErrInvalidCoordinates
	}
	if service.provider == nil {
		return nil, ErrProviderUnavailable
	}
	normalizedQuery := strings.ToLower(strings.Join(strings.Fields(query), " "))
	key := fmt.Sprintf("search:%s:%.4f:%.4f", normalizedQuery, origin.Latitude, origin.Longitude)
	if places, ok := service.cachedPlaces(ctx, key); ok {
		return clonePlaces(places), nil
	}
	places, err := shared(ctx, service, key, func(callCtx context.Context) ([]domain.Place, error) {
		places, err := service.provider.Search(callCtx, query, origin)
		if err == nil {
			service.storePlaces(callCtx, key, clonePlaces(places))
		}
		return places, err
	})
	if err != nil {
		return nil, fmt.Errorf("search locations: %w", err)
	}
	return clonePlaces(places), nil
}

func (service *Service) Nearby(
	ctx context.Context,
	origin domain.Coordinates,
	page int,
) ([]domain.Place, error) {
	if page < 1 || page > _maxNearbyPage {
		return nil, ErrInvalidNearbyPage
	}
	if !origin.Valid() {
		return nil, ErrInvalidCoordinates
	}
	if service.provider == nil {
		return nil, ErrProviderUnavailable
	}
	key := fmt.Sprintf("nearby:%.4f:%.4f:%d", origin.Latitude, origin.Longitude, page)
	if places, ok := service.cachedPlaces(ctx, key); ok {
		return clonePlaces(places), nil
	}
	if domain.IsGuestLookup(ctx) {
		key += ":guest"
		if places, ok := service.cachedPlaces(ctx, key); ok {
			return clonePlaces(places), nil
		}
	}
	places, err := shared(ctx, service, key, func(callCtx context.Context) ([]domain.Place, error) {
		places, err := service.provider.Nearby(callCtx, origin, page)
		if err == nil {
			service.storePlaces(callCtx, key, clonePlaces(places))
		}
		return places, err
	})
	if err != nil {
		return nil, fmt.Errorf("load nearby locations: %w", err)
	}
	return clonePlaces(places), nil
}

func (service *Service) ReverseGeocode(
	ctx context.Context,
	coordinates domain.Coordinates,
) (*domain.Place, error) {
	if !coordinates.Valid() {
		return nil, ErrInvalidCoordinates
	}
	if service.provider == nil {
		return nil, ErrProviderUnavailable
	}
	key := fmt.Sprintf("reverse:%.4f:%.4f", coordinates.Latitude, coordinates.Longitude)
	if place, ok := service.cachedPlace(ctx, key); ok {
		return clonePlace(place), nil
	}
	result, err := shared(ctx, service, key, func(callCtx context.Context) (*domain.Place, error) {
		result, err := service.provider.ReverseGeocode(callCtx, coordinates)
		if err == nil && result != nil {
			service.storePlace(callCtx, key, clonePlace(result))
		}
		return result, err
	})
	if err != nil {
		return nil, fmt.Errorf("reverse geocode location: %w", err)
	}
	return clonePlace(result), nil
}

func (service *Service) Route(
	ctx context.Context,
	origin domain.Coordinates,
	destination domain.Coordinates,
	options domain.RouteOptions,
) (*domain.Route, error) {
	if !origin.Valid() || !destination.Valid() {
		return nil, ErrInvalidCoordinates
	}
	if service.provider == nil {
		return nil, ErrProviderUnavailable
	}
	normalizedOptions, err := options.Normalize()
	if err != nil {
		return nil, fmt.Errorf("%w: %w", ErrInvalidRouteOptions, err)
	}
	key := routeCacheKey(origin, destination, normalizedOptions)
	if route, ok := service.cachedRoute(ctx, key); ok {
		return routeBetween(route, origin, destination), nil
	}
	result, err := shared(ctx, service, key, func(callCtx context.Context) (*domain.Route, error) {
		route, err := service.provider.Route(callCtx, origin, destination, normalizedOptions)
		if err == nil && route != nil {
			service.storeRoute(callCtx, key, cloneRoute(route))
		}
		return route, err
	})
	if err != nil {
		return nil, fmt.Errorf("calculate location route: %w", err)
	}
	return routeBetween(result, origin, destination), nil
}

func (service *Service) Matrix(
	ctx context.Context,
	origin domain.Coordinates,
	destinations []domain.Coordinates,
) (*domain.Matrix, error) {
	invalidOrigin := !origin.Valid()
	invalidDestinationCount := len(destinations) == 0 || len(destinations) > _maxMatrixDestinations
	if invalidOrigin || invalidDestinationCount {
		return nil, ErrInvalidMatrix
	}
	if service.provider == nil {
		return nil, ErrProviderUnavailable
	}
	for _, destination := range destinations {
		if !destination.Valid() {
			return nil, ErrInvalidMatrix
		}
	}
	key := matrixCacheKey(origin, destinations)
	if matrix, ok := service.cachedMatrix(ctx, key); ok {
		return cloneMatrix(matrix), nil
	}
	result, err := shared(ctx, service, key, func(callCtx context.Context) (*domain.Matrix, error) {
		matrix, err := service.provider.Matrix(callCtx, origin, slices.Clone(destinations))
		if err == nil {
			service.storeMatrix(callCtx, key, cloneMatrix(matrix))
		}
		return matrix, err
	})
	if err != nil {
		return nil, fmt.Errorf("calculate location matrix: %w", err)
	}
	return cloneMatrix(result), nil
}

func clonePlaces(values []domain.Place) []domain.Place {
	if values == nil {
		return nil
	}
	cloned := make([]domain.Place, len(values))
	for index, value := range values {
		cloned[index] = value
		cloned[index].Context = maps.Clone(value.Context)
	}
	return cloned
}

func clonePlace(value *domain.Place) *domain.Place {
	if value == nil {
		return nil
	}
	cloned := *value
	cloned.Context = maps.Clone(value.Context)
	return &cloned
}

func cloneRoute(value *domain.Route) *domain.Route {
	if value == nil {
		return nil
	}
	cloned := *value
	if value.Polyline != nil {
		cloned.Polyline = make([][]float64, len(value.Polyline))
		for index, line := range value.Polyline {
			cloned.Polyline[index] = slices.Clone(line)
		}
	}
	return &cloned
}

func cloneMatrix(value *domain.Matrix) *domain.Matrix {
	if value == nil {
		return nil
	}
	cloned := *value
	cloned.DistancesKm = slices.Clone(value.DistancesKm)
	cloned.DurationsMin = slices.Clone(value.DurationsMin)
	return &cloned
}

func (service *Service) cachedPlaces(ctx context.Context, key string) ([]domain.Place, bool) {
	if service.cache == nil {
		return nil, false
	}
	places, err := service.cache.GetPlaces(ctx, key)
	if err != nil {
		service.logCacheReadFailure(ctx, err)
		return nil, false
	}
	return places, true
}

func (service *Service) storePlaces(ctx context.Context, key string, places []domain.Place) {
	if service.cache == nil {
		return
	}
	if err := service.cache.SetPlaces(ctx, key, places); err != nil {
		service.logCacheWriteFailure(ctx, err)
	}
}

func (service *Service) cachedPlace(ctx context.Context, key string) (*domain.Place, bool) {
	if service.cache == nil {
		return nil, false
	}
	place, err := service.cache.GetPlace(ctx, key)
	if err != nil {
		service.logCacheReadFailure(ctx, err)
		return nil, false
	}
	return place, true
}

func (service *Service) storePlace(ctx context.Context, key string, place *domain.Place) {
	if service.cache == nil {
		return
	}
	if err := service.cache.SetPlace(ctx, key, place); err != nil {
		service.logCacheWriteFailure(ctx, err)
	}
}

func (service *Service) cachedMatrix(ctx context.Context, key string) (*domain.Matrix, bool) {
	if service.cache == nil {
		return nil, false
	}
	matrix, err := service.cache.GetMatrix(ctx, key)
	if err != nil {
		service.logCacheReadFailure(ctx, err)
		return nil, false
	}
	return matrix, true
}

func (service *Service) storeMatrix(ctx context.Context, key string, matrix *domain.Matrix) {
	if service.cache == nil {
		return
	}
	if err := service.cache.SetMatrix(ctx, key, matrix); err != nil {
		service.logCacheWriteFailure(ctx, err)
	}
}

func (service *Service) cachedRoute(ctx context.Context, key string) (*domain.Route, bool) {
	if service.cache == nil {
		return nil, false
	}
	route, err := service.cache.GetRoute(ctx, key)
	if err != nil {
		service.logCacheReadFailure(ctx, err)
		return nil, false
	}
	return route, true
}

func (service *Service) storeRoute(ctx context.Context, key string, route *domain.Route) {
	if service.cache == nil {
		return
	}
	if err := service.cache.SetRoute(ctx, key, route); err != nil {
		service.logCacheWriteFailure(ctx, err)
	}
}

// shared runs load once for concurrent callers of the same key. The call is
// detached from the first caller so its cancellation does not fail the
// others; the provider bounds each request with its own timeout.
func shared[T any](
	ctx context.Context,
	service *Service,
	key string,
	load func(context.Context) (T, error),
) (T, error) {
	results := service.flights.DoChan(key, func() (any, error) {
		return load(context.WithoutCancel(ctx))
	})
	select {
	case result := <-results:
		if result.Err != nil {
			var zero T
			return zero, result.Err
		}
		return result.Val.(T), nil
	case <-ctx.Done():
		var zero T
		return zero, ctx.Err()
	}
}

func (service *Service) logCacheReadFailure(ctx context.Context, err error) {
	if !errors.Is(err, ErrCacheMiss) {
		service.log().DebugContext(ctx, "load location cache entry failed", "error", err, "operation", "get")
	}
}

func (service *Service) logCacheWriteFailure(ctx context.Context, err error) {
	service.log().DebugContext(ctx, "store location cache entry failed", "error", err, "operation", "set")
}

func (service *Service) log() *slog.Logger {
	if service != nil && service.logger != nil {
		return service.logger
	}
	return slog.Default()
}

// routeCacheKey rounds to about ten metres, like the other location keys, so
// GPS jitter between requests for the same trip still shares a route.
func routeCacheKey(origin, destination domain.Coordinates, options domain.RouteOptions) string {
	var builder strings.Builder
	fmt.Fprintf(
		&builder,
		"route:%s:%s:%.4f:%.4f:%.4f:%.4f",
		options.Profile,
		options.Preference,
		origin.Latitude,
		origin.Longitude,
		destination.Latitude,
		destination.Longitude,
	)
	for _, point := range options.ExcludePoints {
		fmt.Fprintf(&builder, ":x%.4f:%.4f", point.Latitude, point.Longitude)
	}
	return builder.String()
}

// routeBetween returns a copy of a shared route labelled with the caller's
// own endpoints.
func routeBetween(route *domain.Route, origin, destination domain.Coordinates) *domain.Route {
	cloned := cloneRoute(route)
	if cloned != nil {
		cloned.Origin = origin
		cloned.Destination = destination
	}
	return cloned
}

func matrixCacheKey(origin domain.Coordinates, destinations []domain.Coordinates) string {
	var builder strings.Builder
	fmt.Fprintf(&builder, "matrix:%.4f:%.4f", origin.Latitude, origin.Longitude)
	for _, destination := range destinations {
		fmt.Fprintf(&builder, ":%.4f:%.4f", destination.Latitude, destination.Longitude)
	}
	return builder.String()
}
