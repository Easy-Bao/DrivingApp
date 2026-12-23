package app

import (
	"context"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
)

type DocumentStore interface {
	Create(ctx context.Context, document domain.Document) (created domain.Document, replacedKeys []string, err error)
	Get(ctx context.Context, id int) (domain.Document, error)
	DriverPhotoForPassenger(ctx context.Context, driverID, passengerID int) (domain.Document, error)
	ListByDriver(ctx context.Context, driverID, limit int) ([]domain.Document, error)
	DriverStanding(ctx context.Context, driverID int) (domain.Standing, error)
	ListForReview(ctx context.Context, status domain.Status, limit, offset int) ([]domain.Document, error)
	// Review also returns the driver when this decision completed their registration.
	Review(
		ctx context.Context,
		id, reviewerID int,
		decision domain.ReviewDecision,
	) (domain.Document, *domain.ApprovedDriver, error)
	Reopen(ctx context.Context, id int) (domain.Document, error)
	RemindExpiry(ctx context.Context, id int, sentAt time.Time) (domain.Document, error)
	RemindDueExpiries(ctx context.Context, dueBy, remindBefore, sentAt time.Time) (int, error)
}

type ApprovalNotifier interface {
	NotifyDriverApproved(ctx context.Context, email, name string) error
}

type ObjectStore interface {
	Store(ctx context.Context, content []byte) (string, error)
	Read(ctx context.Context, key string, maxBytes int64) ([]byte, error)
	Delete(ctx context.Context, key string) error
}
