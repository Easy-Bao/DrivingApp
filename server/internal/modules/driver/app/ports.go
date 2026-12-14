package app

import (
	"context"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
)

type DocumentStore interface {
	Create(ctx context.Context, document domain.Document) (created domain.Document, replacedKeys []string, err error)
	Get(ctx context.Context, id int) (domain.Document, error)
	ListByDriver(ctx context.Context, driverID, limit int) ([]domain.Document, error)
	IsDriverVerified(ctx context.Context, driverID int) (bool, error)
	ListForReview(ctx context.Context, status domain.Status, limit, offset int) ([]domain.Document, error)
	Review(ctx context.Context, id, reviewerID int, status domain.Status) (domain.Document, error)
}

type ObjectStore interface {
	Store(ctx context.Context, content []byte) (string, error)
	Read(ctx context.Context, key string, maxBytes int64) ([]byte, error)
	Delete(ctx context.Context, key string) error
}
