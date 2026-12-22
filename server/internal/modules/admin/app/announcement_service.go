package app

import (
	"context"
	"errors"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const AnnouncementListLimit = 50

type AnnouncementStore interface {
	SendAnnouncement(ctx context.Context, adminID int, draft domain.AnnouncementDraft, requestID string) (domain.Announcement, error)
	Announcements(ctx context.Context, limit int) ([]domain.Announcement, error)
}

type AnnouncementService struct {
	store AnnouncementStore
}

func NewAnnouncementService(store AnnouncementStore) *AnnouncementService {
	return &AnnouncementService{store: store}
}

func (service *AnnouncementService) Send(
	ctx context.Context,
	adminID int,
	draft domain.AnnouncementDraft,
	requestID string,
) (domain.Announcement, error) {
	if service == nil || service.store == nil {
		return domain.Announcement{}, fmt.Errorf("send announcement: %w", errStoreNotConfigured)
	}
	if adminID <= 0 {
		return domain.Announcement{}, errors.New("send announcement: the acting admin is unknown")
	}
	announcement, err := service.store.SendAnnouncement(ctx, adminID, draft, requestID)
	if err != nil {
		return domain.Announcement{}, fmt.Errorf("send announcement: %w", err)
	}
	return announcement, nil
}

func (service *AnnouncementService) Announcements(ctx context.Context) ([]domain.Announcement, error) {
	if service == nil || service.store == nil {
		return nil, fmt.Errorf("list announcements: %w", errStoreNotConfigured)
	}
	announcements, err := service.store.Announcements(ctx, AnnouncementListLimit)
	if err != nil {
		return nil, fmt.Errorf("list announcements: %w", err)
	}
	return announcements, nil
}
