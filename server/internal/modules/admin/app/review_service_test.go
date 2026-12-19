package app_test

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubReviewStore struct {
	reviews       []domain.ManagedReview
	err           error
	gotLimit      int
	hideCalls     int
	restoreCalls  int
	gotReviewID   int
	gotAdminID    int
	gotReason     string
	gotHiddenAt   time.Time
	gotRestoredID int
}

func (stub *stubReviewStore) Reviews(_ context.Context, _ domain.ListQuery, limit int) ([]domain.ManagedReview, error) {
	stub.gotLimit = limit
	if stub.err != nil {
		return nil, stub.err
	}
	return stub.reviews, nil
}

func (stub *stubReviewStore) HideReviewComment(_ context.Context, reviewID, adminID int, reason string, at time.Time) error {
	stub.hideCalls++
	stub.gotReviewID = reviewID
	stub.gotAdminID = adminID
	stub.gotReason = reason
	stub.gotHiddenAt = at
	return stub.err
}

func (stub *stubReviewStore) RestoreReviewComment(_ context.Context, reviewID int) error {
	stub.restoreCalls++
	stub.gotRestoredID = reviewID
	return stub.err
}

func TestReviewServiceNilGuards(t *testing.T) {
	t.Parallel()

	services := []*adminapp.ReviewService{nil, adminapp.NewReviewService(nil)}
	for i, service := range services {
		if _, err := service.Reviews(t.Context(), domain.ListQuery{}); err == nil {
			t.Fatalf("case %d: Reviews() error = nil, want error", i)
		}
		if err := service.HideComment(t.Context(), 1, 2, "abusive"); err == nil {
			t.Fatalf("case %d: HideComment() error = nil, want error", i)
		}
		if err := service.RestoreComment(t.Context(), 1); err == nil {
			t.Fatalf("case %d: RestoreComment() error = nil, want error", i)
		}
	}
}

func TestReviewServiceReviews(t *testing.T) {
	t.Parallel()

	base := time.Date(2026, 8, 10, 12, 0, 0, 0, time.UTC)
	rows := make([]domain.ManagedReview, adminapp.ReviewListLimit+1)
	for i := range rows {
		rows[i] = domain.ManagedReview{
			ID:        2000 - i,
			Kind:      domain.ReviewKindDriver,
			CreatedAt: base.Add(-time.Duration(i) * time.Second),
		}
	}
	store := &stubReviewStore{reviews: rows}
	page, err := adminapp.NewReviewService(store).Reviews(t.Context(), domain.ListQuery{})
	if err != nil {
		t.Fatalf("Reviews() error = %v", err)
	}
	if store.gotLimit != adminapp.ReviewListLimit+1 || len(page.Items) != adminapp.ReviewListLimit || !page.HasMore() {
		t.Fatalf("Reviews() = (%d items, next=%q, limit=%d)", len(page.Items), page.NextCursor, store.gotLimit)
	}
	last := page.Items[len(page.Items)-1]
	wantCursor := (domain.ListCursor{At: last.CreatedAt, ID: int64(last.ID), Tag: string(last.Kind)}).String()
	if page.NextCursor != wantCursor {
		t.Fatalf("NextCursor = %q, want %q", page.NextCursor, wantCursor)
	}
}

func TestReviewServiceHideAndRestoreComment(t *testing.T) {
	t.Parallel()

	t.Run("validates id and moderation reason", func(t *testing.T) {
		t.Parallel()

		cases := []struct {
			name     string
			reviewID int
			reason   string
			want     error
		}{
			{name: "zero id", reviewID: 0, reason: "spam", want: domain.ErrReviewNotFound},
			{name: "negative id", reviewID: -2, reason: "spam", want: domain.ErrReviewNotFound},
			{name: "blank reason", reviewID: 4, reason: "   ", want: domain.ErrReviewNoteRequired},
			{name: "overlong reason", reviewID: 4, reason: strings.Repeat("r", domain.MaxModerationReasonLength+1), want: domain.ErrReviewNoteTooLong},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				t.Parallel()

				store := &stubReviewStore{}
				if err := adminapp.NewReviewService(store).HideComment(t.Context(), tc.reviewID, 9, tc.reason); !errors.Is(err, tc.want) {
					t.Fatalf("HideComment() error = %v, want %v", err, tc.want)
				}
				if store.hideCalls != 0 {
					t.Fatalf("store.HideReviewComment called %d times, want 0", store.hideCalls)
				}
			})
		}
	})

	t.Run("trims reason and records UTC timestamp", func(t *testing.T) {
		t.Parallel()

		store := &stubReviewStore{}
		if err := adminapp.NewReviewService(store).HideComment(t.Context(), 14, 3, "  contains phone number  "); err != nil {
			t.Fatalf("HideComment() error = %v", err)
		}
		if store.gotReviewID != 14 || store.gotAdminID != 3 || store.gotReason != "contains phone number" {
			t.Fatalf("store received (%d, %d, %q)", store.gotReviewID, store.gotAdminID, store.gotReason)
		}
		if store.gotHiddenAt.IsZero() || store.gotHiddenAt.Location() != time.UTC {
			t.Fatalf("hidden timestamp = %v, want non-zero UTC", store.gotHiddenAt)
		}
	})

	t.Run("restore validates id and wraps store error", func(t *testing.T) {
		t.Parallel()

		store := &stubReviewStore{}
		service := adminapp.NewReviewService(store)
		if err := service.RestoreComment(t.Context(), 0); !errors.Is(err, domain.ErrReviewNotFound) {
			t.Fatalf("RestoreComment(0) error = %v, want ErrReviewNotFound", err)
		}
		if store.restoreCalls != 0 {
			t.Fatalf("store.RestoreReviewComment called %d times, want 0", store.restoreCalls)
		}

		if err := service.RestoreComment(t.Context(), 14); err != nil {
			t.Fatalf("RestoreComment(14) error = %v", err)
		}
		if store.gotRestoredID != 14 {
			t.Fatalf("restored review id = %d, want 14", store.gotRestoredID)
		}

		boom := errors.New("db error")
		if err := adminapp.NewReviewService(&stubReviewStore{err: boom}).RestoreComment(t.Context(), 14); !errors.Is(err, boom) {
			t.Fatalf("RestoreComment() error = %v, want %v", err, boom)
		}
	})
}
