package app_test

import (
	"context"
	"errors"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type stubAnnouncementStore struct {
	err          error
	sendCalls    int
	gotAdminID   int
	gotDraft     domain.AnnouncementDraft
	gotRequestID string
	gotLimit     int
}

func (stub *stubAnnouncementStore) SendAnnouncement(
	_ context.Context,
	adminID int,
	draft domain.AnnouncementDraft,
	requestID string,
) (domain.Announcement, error) {
	stub.sendCalls++
	stub.gotAdminID, stub.gotDraft, stub.gotRequestID = adminID, draft, requestID
	if stub.err != nil {
		return domain.Announcement{}, stub.err
	}
	return domain.Announcement{ID: 4, Audience: draft.Audience, Title: draft.Title, Body: draft.Body, RecipientCount: 12}, nil
}

func (stub *stubAnnouncementStore) Announcements(_ context.Context, limit int) ([]domain.Announcement, error) {
	stub.gotLimit = limit
	return []domain.Announcement{{ID: 4}}, stub.err
}

func TestAnnouncementService(t *testing.T) {
	t.Parallel()
	draft := domain.AnnouncementDraft{Audience: domain.AnnouncementRiders, Title: "Hello", Body: "Pilot starts Monday."}

	var nilService *adminapp.AnnouncementService
	if _, err := nilService.Send(t.Context(), 9, draft, "req-1"); err == nil {
		t.Fatal("nil Send() error = nil, want error")
	}
	if _, err := adminapp.NewAnnouncementService(nil).Announcements(t.Context()); err == nil {
		t.Fatal("nil store Announcements() error = nil, want error")
	}

	store := &stubAnnouncementStore{}
	service := adminapp.NewAnnouncementService(store)
	if _, err := service.Send(t.Context(), 0, draft, "req-1"); err == nil || store.sendCalls != 0 {
		t.Fatalf("Send(admin 0) = %v after %d store calls, want an error before the store", err, store.sendCalls)
	}

	sent, err := service.Send(t.Context(), 9, draft, "req-2")
	if err != nil {
		t.Fatalf("Send() error = %v", err)
	}
	if sent.RecipientCount != 12 || store.gotAdminID != 9 || store.gotDraft != draft || store.gotRequestID != "req-2" {
		t.Fatalf("sent = %+v, store = (%d, %+v, %q)", sent, store.gotAdminID, store.gotDraft, store.gotRequestID)
	}

	if _, err := service.Announcements(t.Context()); err != nil || store.gotLimit != adminapp.AnnouncementListLimit {
		t.Fatalf("Announcements() error = %v, limit = %d", err, store.gotLimit)
	}

	store.err = domain.ErrAnnouncementNoRecipients
	if _, err := service.Send(t.Context(), 9, draft, "req-3"); !errors.Is(err, domain.ErrAnnouncementNoRecipients) {
		t.Fatalf("Send() error = %v, want %v", err, domain.ErrAnnouncementNoRecipients)
	}
}
