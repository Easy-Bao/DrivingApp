package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const ReviewListLimit = 200

type ReviewStore interface {
	Reviews(ctx context.Context, limit int) ([]domain.ManagedReview, error)
	HideReviewComment(ctx context.Context, reviewID, adminID int, reason string, at time.Time) error
	RestoreReviewComment(ctx context.Context, reviewID int) error
}

type ReviewService struct {
	store ReviewStore
	now   func() time.Time
}

func NewReviewService(store ReviewStore) *ReviewService {
	return &ReviewService{store: store, now: time.Now}
}

func (service *ReviewService) Reviews(ctx context.Context) ([]domain.ManagedReview, bool, error) {
	reviews, err := service.store.Reviews(ctx, ReviewListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list reviews: %w", err)
	}
	items, more := trimPage(reviews, ReviewListLimit)
	return items, more, nil
}

func (service *ReviewService) HideComment(ctx context.Context, reviewID, adminID int, rawReason string) error {
	if reviewID <= 0 {
		return domain.ErrReviewNotFound
	}
	reason, err := domain.NewReviewNote(rawReason, domain.MaxModerationReasonLength)
	if err != nil {
		return err
	}
	if err := service.store.HideReviewComment(ctx, reviewID, adminID, reason, service.now().UTC()); err != nil {
		return fmt.Errorf("hide review comment: %w", err)
	}
	return nil
}

func (service *ReviewService) RestoreComment(ctx context.Context, reviewID int) error {
	if reviewID <= 0 {
		return domain.ErrReviewNotFound
	}
	if err := service.store.RestoreReviewComment(ctx, reviewID); err != nil {
		return fmt.Errorf("restore review comment: %w", err)
	}
	return nil
}
