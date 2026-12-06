package app

import (
	"context"
	"errors"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/places/domain"
)

var ErrCacheMiss = errors.New("location cache miss")

type Cache interface {
	GetPlaces(ctx context.Context, key string) ([]domain.Place, error)
	SetPlaces(ctx context.Context, key string, places []domain.Place) error
	GetPlace(ctx context.Context, key string) (*domain.Place, error)
	SetPlace(ctx context.Context, key string, place *domain.Place) error
	GetMatrix(ctx context.Context, key string) (*domain.Matrix, error)
	SetMatrix(ctx context.Context, key string, matrix *domain.Matrix) error
	GetRoute(ctx context.Context, key string) (*domain.Route, error)
	SetRoute(ctx context.Context, key string, route *domain.Route) error
}

type Provider interface {
	Search(ctx context.Context, query string, origin domain.Coordinates) ([]domain.Place, error)
	Nearby(ctx context.Context, origin domain.Coordinates, page int) ([]domain.Place, error)
	ReverseGeocode(ctx context.Context, coordinates domain.Coordinates) (*domain.Place, error)
	Route(ctx context.Context, origin, destination domain.Coordinates, options domain.RouteOptions) (*domain.Route, error)
	Matrix(ctx context.Context, origin domain.Coordinates, destinations []domain.Coordinates) (*domain.Matrix, error)
}
