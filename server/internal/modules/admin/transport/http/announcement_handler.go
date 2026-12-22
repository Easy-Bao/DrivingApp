package http

import (
	"errors"
	"fmt"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const announcementsUnavailable = "Announcements are temporarily unavailable."

type announcementRequest struct {
	Audience string `json:"audience"`
	Title    string `json:"title"`
	Body     string `json:"body"`
}

type announcementResponse struct {
	ID             int                         `json:"id"`
	Audience       domain.AnnouncementAudience `json:"audience"`
	Title          string                      `json:"title"`
	Body           string                      `json:"body"`
	RecipientCount int                         `json:"recipient_count"`
	SentByName     string                      `json:"sent_by_name"`
	CreatedAt      time.Time                   `json:"created_at"`
}

func newAnnouncementResponse(announcement domain.Announcement) announcementResponse {
	return announcementResponse{
		ID:             announcement.ID,
		Audience:       announcement.Audience,
		Title:          announcement.Title,
		Body:           announcement.Body,
		RecipientCount: announcement.RecipientCount,
		SentByName:     announcement.SentByName,
		CreatedAt:      announcement.CreatedAt.UTC(),
	}
}

func (handler *Handler) announcementsReady(w http.ResponseWriter) bool {
	if handler == nil || handler.announcements == nil {
		response.Error(w, http.StatusInternalServerError, announcementsUnavailable)
		return false
	}
	return true
}

func (handler *Handler) Announcements(w http.ResponseWriter, r *http.Request) {
	if !handler.announcementsReady(w) {
		return
	}
	announcements, err := handler.announcements.Announcements(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, announcementsUnavailable)
		return
	}
	items := make([]announcementResponse, 0, len(announcements))
	for _, announcement := range announcements {
		items = append(items, newAnnouncementResponse(announcement))
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items})
}

func (handler *Handler) SendAnnouncement(w http.ResponseWriter, r *http.Request) {
	if !handler.announcementsReady(w) {
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	var payload announcementRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSmallPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid announcement payload")
		return
	}
	draft, err := domain.NewAnnouncementDraft(payload.Audience, payload.Title, payload.Body)
	if err != nil {
		writeAnnouncementError(w, err)
		return
	}
	sent, err := handler.announcements.Send(r.Context(), adminID, draft, middleware.RequestIDFromRequest(r))
	if err != nil {
		writeAnnouncementError(w, err)
		return
	}
	response.JSON(w, http.StatusCreated, newAnnouncementResponse(sent))
}

func writeAnnouncementError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrAnnouncementAudience):
		response.Error(w, http.StatusUnprocessableEntity, "Choose who receives the announcement: drivers, riders or everyone.")
	case errors.Is(err, domain.ErrAnnouncementTitle):
		response.Error(w, http.StatusUnprocessableEntity,
			fmt.Sprintf("Write a title of up to %d characters.", domain.MaxAnnouncementTitleLength))
	case errors.Is(err, domain.ErrAnnouncementBody):
		response.Error(w, http.StatusUnprocessableEntity,
			fmt.Sprintf("Write a message of up to %d characters.", domain.MaxAnnouncementBodyLength))
	case errors.Is(err, domain.ErrAnnouncementNoRecipients):
		response.Error(w, http.StatusConflict, "No active account matches this audience yet, so nothing was sent.")
	default:
		response.Error(w, http.StatusInternalServerError, announcementsUnavailable)
	}
}
