package http

import (
	"errors"
	"io"
	"log/slog"
	"net/http"
	"strconv"
	"strings"
	"time"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

const _defaultMessagePageSize = 50

type Handler struct {
	service  *application.Service
	verifier *security.TokenManager
}

type Dependencies struct {
	Service       *application.Service
	Verifier      *security.TokenManager
	RouteSecurity *middleware.RouteSecurity
}

func NewHandler(dependencies Dependencies) *Handler {
	return &Handler{service: dependencies.Service, verifier: dependencies.Verifier}
}

func (handler *Handler) CreateRoom(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	var input struct {
		RideID string `json:"ride_id"`
	}
	if sharedrequest.DecodeJSONV2(writer, request, &input, 8<<10) != nil {
		response.Error(writer, http.StatusBadRequest, "invalid chat room")
		return
	}
	input.RideID = strings.TrimSpace(input.RideID)
	if input.RideID == "" {
		response.Error(writer, http.StatusBadRequest, "ride id is required")
		return
	}
	if err := handler.service.OpenRideRoom(request.Context(), input.RideID, identity); err != nil {
		response.Error(writer, chatErrorStatus(err), "could not create chat room")
		return
	}
	response.JSON(writer, http.StatusCreated, map[string]any{"room_id": input.RideID, "status": "open"})
}

func (handler *Handler) Messages(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	query := request.URL.Query()
	if query.Has("limit") || query.Has("before") {
		handler.messagePage(writer, request, identity)
		return
	}
	items, err := handler.service.MessagesForUser(request.Context(), chi.URLParam(request, "roomID"), identity)
	if err != nil {
		response.Error(writer, chatErrorStatus(err), "could not load chat messages")
		return
	}
	response.JSON(writer, http.StatusOK, map[string]any{"messages": NewMessageResponses(items)})
}

// SendMessage accepts text over HTTP for networks that block websockets.
func (handler *Handler) SendMessage(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	var input struct {
		Text            string `json:"text"`
		ClientMessageID string `json:"client_message_id"`
	}
	if sharedrequest.DecodeJSONV2(writer, request, &input, 16<<10) != nil {
		response.Error(writer, http.StatusBadRequest, "invalid chat message")
		return
	}
	message, err := handler.service.SendText(
		request.Context(),
		chi.URLParam(request, "roomID"),
		identity,
		strings.TrimSpace(input.ClientMessageID),
		input.Text,
	)
	if err != nil {
		response.Error(writer, chatErrorStatus(err), "could not send chat message")
		return
	}
	response.JSON(writer, http.StatusCreated, NewMessageResponse(message))
}

// messagePage answers paged history requests; a request without limit or
// before keeps the full-room response older app versions read.
func (handler *Handler) messagePage(writer http.ResponseWriter, request *http.Request, identity string) {
	query := request.URL.Query()
	limit := _defaultMessagePageSize
	if raw := query.Get("limit"); raw != "" {
		parsed, err := strconv.Atoi(raw)
		if err != nil || parsed <= 0 || parsed > application.MaxMessagePageSize {
			response.Error(writer, http.StatusBadRequest, "limit must be between 1 and 100")
			return
		}
		limit = parsed
	}
	page, err := handler.service.MessagePageForUser(
		request.Context(),
		chi.URLParam(request, "roomID"),
		identity,
		strings.TrimSpace(query.Get("before")),
		limit,
	)
	if err != nil {
		response.Error(writer, chatErrorStatus(err), "could not load chat messages")
		return
	}
	nextBefore := ""
	if page.HasMore && len(page.Messages) > 0 {
		nextBefore = page.Messages[0].ID
	}
	response.JSON(writer, http.StatusOK, map[string]any{
		"messages":    NewMessageResponses(page.Messages),
		"has_more":    page.HasMore,
		"next_before": nextBefore,
	})
}

// Unread lets trip screens badge the chat without downloading message bodies.
func (handler *Handler) Unread(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	var after time.Time
	if raw := strings.TrimSpace(request.URL.Query().Get("after")); raw != "" {
		parsed, err := time.Parse(time.RFC3339Nano, raw)
		if err != nil {
			response.Error(writer, http.StatusBadRequest, "after must be an RFC 3339 time")
			return
		}
		after = parsed
	}
	summary, err := handler.service.UnreadSummaryForUser(request.Context(), chi.URLParam(request, "roomID"), identity, after)
	if err != nil {
		response.Error(writer, chatErrorStatus(err), "could not count unread chat messages")
		return
	}
	body := map[string]any{"unread_count": summary.Count}
	if summary.LatestPeerMessageAt != "" {
		body["latest_peer_message_at"] = summary.LatestPeerMessageAt
	}
	response.JSON(writer, http.StatusOK, body)
}

func (handler *Handler) Resolve(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	roomID := chi.URLParam(request, "roomID")
	if err := handler.service.ResolveForUser(request.Context(), roomID, identity); err != nil {
		response.Error(writer, chatErrorStatus(err), "could not resolve chat room")
		return
	}
	response.JSON(writer, http.StatusOK, map[string]any{"room_id": roomID, "status": "resolved"})
}

func (handler *Handler) authorize(writer http.ResponseWriter, request *http.Request) (string, bool) {
	if handler == nil || handler.service == nil {
		response.Error(writer, http.StatusServiceUnavailable, "chat service is unavailable")
		return "", false
	}
	identity, ok := handler.identity(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return "", false
	}
	return identity, true
}

func (handler *Handler) identity(request *http.Request) (string, bool) {
	identity, ok := middleware.IdentityFromRequest(request, handler.verifier)
	return identity.Subject, ok
}

func chatErrorStatus(err error) int {
	switch {
	case errors.Is(err, domain.ErrInvalidRoom), errors.Is(err, domain.ErrInvalidMessage):
		return http.StatusBadRequest
	case errors.Is(err, domain.ErrRoomConflict), errors.Is(err, domain.ErrRideInProgress):
		return http.StatusConflict
	case errors.Is(err, domain.ErrRoomLocked):
		return http.StatusLocked
	case errors.Is(err, domain.ErrForbidden):
		return http.StatusForbidden
	case errors.Is(err, domain.ErrRoomUnavailable):
		return http.StatusServiceUnavailable
	default:
		return http.StatusInternalServerError
	}
}

func (handler *Handler) SendImage(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	request.Body = http.MaxBytesReader(writer, request.Body, application.MaxImageBytes+(64<<10))
	if err := request.ParseMultipartForm(application.MaxImageBytes); err != nil {
		response.Error(writer, http.StatusBadRequest, "Choose a JPEG or PNG picture up to 5 MB.")
		return
	}
	defer func() {
		_ = request.MultipartForm.RemoveAll()
	}()
	file, _, err := request.FormFile("photo")
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "picture is required")
		return
	}
	defer file.Close()
	content, err := io.ReadAll(io.LimitReader(file, application.MaxImageBytes+1))
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "could not read picture")
		return
	}
	clientMessageID := strings.TrimSpace(request.FormValue("client_message_id"))
	message, err := handler.service.SendImage(request.Context(), chi.URLParam(request, "roomID"), identity, clientMessageID, content)
	if err != nil {
		response.Error(writer, chatErrorStatus(err), "could not send picture")
		return
	}
	response.JSON(writer, http.StatusCreated, NewMessageResponse(message))
}

func (handler *Handler) Image(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	content, contentType, err := handler.service.Image(request.Context(), chi.URLParam(request, "roomID"), identity, chi.URLParam(request, "messageID"))
	if err != nil {
		response.Error(writer, chatErrorStatus(err), "could not load picture")
		return
	}
	writer.Header().Set("Content-Type", contentType)
	writer.Header().Set("Cache-Control", "private, no-store")
	writer.Header().Set("X-Content-Type-Options", "nosniff")
	if _, err := writer.Write(content); err != nil {
		slog.DebugContext(request.Context(), "write chat image response failed", "error", err)
	}
}

func (handler *Handler) MarkRead(writer http.ResponseWriter, request *http.Request) {
	identity, ok := handler.authorize(writer, request)
	if !ok {
		return
	}
	var input struct {
		MessageID string `json:"message_id"`
	}
	if err := sharedrequest.DecodeJSONV2(writer, request, &input, 8<<10); err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid read receipt")
		return
	}
	input.MessageID = strings.TrimSpace(input.MessageID)
	if input.MessageID == "" {
		response.Error(writer, http.StatusBadRequest, "message id is required")
		return
	}
	if err := handler.service.MarkRead(request.Context(), chi.URLParam(request, "roomID"), identity, input.MessageID); err != nil {
		response.Error(writer, chatErrorStatus(err), "could not save read receipt")
		return
	}
	writer.WriteHeader(http.StatusNoContent)
}
