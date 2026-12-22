package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type announcementStoreStub struct {
	recipients int
	sent       []domain.AnnouncementDraft
	senders    []int
}

func (stub *announcementStoreStub) SendAnnouncement(
	_ context.Context,
	adminID int,
	draft domain.AnnouncementDraft,
	_ string,
) (domain.Announcement, error) {
	if stub.recipients == 0 {
		return domain.Announcement{}, domain.ErrAnnouncementNoRecipients
	}
	stub.sent = append(stub.sent, draft)
	stub.senders = append(stub.senders, adminID)
	return domain.Announcement{
		ID: len(stub.sent), Audience: draft.Audience, Title: draft.Title, Body: draft.Body,
		RecipientCount: stub.recipients, CreatedAt: time.Date(2026, 12, 21, 4, 0, 0, 0, time.UTC),
	}, nil
}

func (stub *announcementStoreStub) Announcements(context.Context, int) ([]domain.Announcement, error) {
	return []domain.Announcement{{
		ID: 1, Audience: domain.AnnouncementDrivers, Title: "Pilot", Body: "Starts Monday.",
		RecipientCount: 20, SentByName: "Ops Admin", CreatedAt: time.Date(2026, 12, 21, 4, 0, 0, 0, time.UTC),
	}}, nil
}

func TestAnnouncementsAreSentAndListedByAdminsOnly(t *testing.T) {
	store := &announcementStoreStub{recipients: 20}
	manager := security.NewTokenManager("admin-announcement-handler-test-secret")
	mux := chi.NewRouter()
	mux.Use(middleware.RequestID)
	NewRouter(RouterDependencies{
		Services: Services{Announcements: adminapp.NewAnnouncementService(store)},
		Verifier: manager,
	}).RegisterRoutes(mux)
	send := func(method, role, body string) *httptest.ResponseRecorder {
		request := httptest.NewRequest(method, api.V1Prefix+"/admin/announcements", strings.NewReader(body))
		request.Header.Set("Content-Type", "application/json")
		if role != "" {
			token, err := manager.IssueWithRole("9", role)
			if err != nil {
				t.Fatal(err)
			}
			request.Header.Set("Authorization", "Bearer "+token)
		}
		writer := httptest.NewRecorder()
		mux.ServeHTTP(writer, request)
		return writer
	}
	body := `{"audience":"drivers","title":" Pilot starts Monday ","body":"Please update the app."}`

	if writer := send(http.MethodPost, "", body); writer.Code != http.StatusUnauthorized {
		t.Fatalf("anonymous status = %d, want 401", writer.Code)
	}
	for _, role := range []string{security.RoleDriver, security.RolePassenger} {
		if writer := send(http.MethodPost, role, body); writer.Code != http.StatusForbidden {
			t.Fatalf("%s status = %d, want 403", role, writer.Code)
		}
		if writer := send(http.MethodGet, role, ""); writer.Code != http.StatusForbidden {
			t.Fatalf("%s list status = %d, want 403", role, writer.Code)
		}
	}
	if len(store.sent) != 0 {
		t.Fatal("only admins may send an announcement")
	}

	created := send(http.MethodPost, security.RoleAdmin, body)
	if created.Code != http.StatusCreated ||
		!strings.Contains(created.Body.String(), `"title":"Pilot starts Monday"`) ||
		!strings.Contains(created.Body.String(), `"recipient_count":20`) {
		t.Fatalf("send = %d %s", created.Code, created.Body.String())
	}
	if store.senders[0] != 9 {
		t.Fatalf("sender = %d, want the signed-in admin 9", store.senders[0])
	}

	list := send(http.MethodGet, security.RoleAdmin, "")
	if list.Code != http.StatusOK || !strings.Contains(list.Body.String(), `"sent_by_name":"Ops Admin"`) {
		t.Fatalf("list = %d %s", list.Code, list.Body.String())
	}

	for body, want := range map[string]int{
		`{"audience":"admins","title":"Hi","body":"Hello"}`:  http.StatusUnprocessableEntity,
		`{"audience":"riders","title":"","body":"Hello"}`:    http.StatusUnprocessableEntity,
		`{"audience":"riders","title":"Hi","body":"   "}`:    http.StatusUnprocessableEntity,
		`{"audience":"riders","title":"Hi","body":"Hello",}`: http.StatusBadRequest,
	} {
		if writer := send(http.MethodPost, security.RoleAdmin, body); writer.Code != want {
			t.Fatalf("body %s status = %d, want %d (%s)", body, writer.Code, want, writer.Body.String())
		}
	}
	store.recipients = 0
	if writer := send(http.MethodPost, security.RoleAdmin, body); writer.Code != http.StatusConflict {
		t.Fatalf("no recipients status = %d, want 409", writer.Code)
	}
	if len(store.sent) != 1 {
		t.Fatalf("invalid requests sent %d extra announcements", len(store.sent)-1)
	}
}
