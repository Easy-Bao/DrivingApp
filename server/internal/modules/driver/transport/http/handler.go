package http

import (
	"errors"
	"fmt"
	"io"
	"log/slog"
	"math"
	"net/http"
	"strconv"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/go-chi/chi/v5"
)

const _maxReviewPayloadBytes int64 = 2 << 10

type Handler struct {
	service *app.DocumentService
}

func NewHandler(service *app.DocumentService) *Handler {
	return &Handler{service: service}
}

func (handler *Handler) Upload(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	limit := handler.service.MaxDocumentBytes()
	content, err := io.ReadAll(io.LimitReader(request.Body, limitWithLookahead(limit)))
	if err != nil {
		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			response.Error(writer, http.StatusRequestEntityTooLarge, "The document is too large.")
			return
		}
		response.Error(writer, http.StatusBadRequest, "The document body could not be read.")
		return
	}
	if int64(len(content)) > limit {
		response.Error(writer, http.StatusRequestEntityTooLarge, "The document is too large.")
		return
	}
	handler.upload(
		writer,
		request,
		driverID,
		request.URL.Query().Get("type"),
		request.Header.Get("Content-Type"),
		content,
	)
}

func (handler *Handler) UploadMultipart(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	content, contentType, tooLarge, err := readMultipartDocument(
		request,
		handler.service.MaxDocumentBytes(),
	)
	if tooLarge {
		response.Error(writer, http.StatusRequestEntityTooLarge, "The document is too large.")
		return
	}
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid document upload")
		return
	}
	handler.upload(
		writer,
		request,
		driverID,
		chi.URLParam(request, "type"),
		contentType,
		content,
	)
}

func (handler *Handler) upload(
	writer http.ResponseWriter,
	request *http.Request,
	driverID int,
	rawType string,
	claimedContentType string,
	content []byte,
) {
	item, err := handler.service.Upload(
		request.Context(),
		driverID,
		rawType,
		claimedContentType,
		content,
	)
	if err != nil {
		documentType, _ := domain.ParseType(rawType)
		if errors.Is(err, domain.ErrUnsupportedContentType) && !documentType.Accepts("application/pdf") {
			response.Error(writer, http.StatusUnsupportedMediaType, "Only JPEG and PNG images are supported for a "+documentType.Label()+".")
			return
		}
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusCreated, NewDocumentResponse(item))
}

func readMultipartDocument(request *http.Request, limit int64) ([]byte, string, bool, error) {
	reader, err := request.MultipartReader()
	if err != nil {
		return nil, "", false, err
	}
	part, err := reader.NextPart()
	if err != nil {
		return nil, "", false, err
	}
	defer part.Close()
	if part.FormName() != "document" || part.FileName() == "" {
		return nil, "", false, errors.New("document file part is required")
	}
	contentType := part.Header.Get("Content-Type")
	content, err := io.ReadAll(io.LimitReader(part, limitWithLookahead(limit)))
	if err != nil {
		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			return nil, "", true, nil
		}
		return nil, "", false, err
	}
	if int64(len(content)) > limit {
		return nil, "", true, nil
	}
	nextPart, err := reader.NextPart()
	if err == nil {
		_ = nextPart.Close()
		return nil, "", false, errors.New("unexpected multipart field")
	}
	if !errors.Is(err, io.EOF) {
		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			return nil, "", true, nil
		}
		return nil, "", false, err
	}
	return content, contentType, false, nil
}

func limitWithLookahead(limit int64) int64 {
	if limit == math.MaxInt64 {
		return limit
	}
	return limit + 1
}

func (handler *Handler) Status(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	verification, err := handler.service.Status(request.Context(), driverID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, map[string]any{
		"documents":     NewDocumentResponses(verification.Documents),
		"verified":      verification.Verified,
		"can_go_online": verification.CanGoOnline,
	})
}

func (handler *Handler) DriverContent(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	documentID, err := documentID(request)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid document id")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	content, err := handler.service.DriverContent(request.Context(), driverID, documentID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	if err := writeDocumentContent(writer, content); err != nil {
		slog.DebugContext(request.Context(), "write driver document response failed", "error", err)
	}
}

func (handler *Handler) DriverPhoto(writer http.ResponseWriter, request *http.Request) {
	passengerID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	driverID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid driver id")
	if !ok {
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	content, err := handler.service.DriverPhoto(request.Context(), driverID, passengerID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	if err := writeDocumentContent(writer, content); err != nil {
		slog.DebugContext(request.Context(), "write driver photo response failed", "error", err)
	}
}

func (handler *Handler) ReviewQueue(writer http.ResponseWriter, request *http.Request) {
	status := domain.Status(request.URL.Query().Get("status"))
	if status == "" {
		status = domain.Pending
	}
	page, err := sharedrequest.ParseOffsetPagination(request.URL.Query(), 25, 100)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid pagination")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	items, err := handler.service.ReviewQueue(request.Context(), status, page.Limit, page.Offset)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(
		writer,
		http.StatusOK,
		response.NewOffsetPage(NewDocumentResponses(items), page.Limit, page.Offset),
	)
}

func (handler *Handler) Review(writer http.ResponseWriter, request *http.Request) {
	reviewerID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	documentID, err := documentID(request)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid document id")
		return
	}
	var payload ReviewRequest
	if sharedrequest.DecodeJSONV2(writer, request, &payload, _maxReviewPayloadBytes) != nil {
		response.Error(writer, http.StatusBadRequest, "invalid review payload")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	decision, err := domain.NewReviewDecision(
		payload.Status,
		payload.Reason,
		payload.ExpiresOn,
		handler.service.Today(),
	)
	if err != nil {
		writeReviewDecisionError(writer, err)
		return
	}
	item, err := handler.service.Review(request.Context(), documentID, reviewerID, decision)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, NewDocumentResponse(item))
}

func (handler *Handler) AdminContent(writer http.ResponseWriter, request *http.Request) {
	documentID, err := documentID(request)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid document id")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	content, err := handler.service.AdminContent(request.Context(), documentID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	if err := writeDocumentContent(writer, content); err != nil {
		slog.DebugContext(request.Context(), "write admin document response failed", "error", err)
	}
}

func (handler *Handler) ensureService(writer http.ResponseWriter) bool {
	if handler != nil && handler.service != nil {
		return true
	}
	writeServiceError(writer, app.ErrServiceUnavailable)
	return false
}

func documentID(request *http.Request) (int, error) {
	id, ok := sharedrequest.ParsePositiveInt32Param(request, "id")
	if !ok {
		return 0, domain.ErrInvalidDocument
	}
	return id, nil
}

func writeDocumentContent(writer http.ResponseWriter, content domain.Content) error {
	writer.Header().Set("Cache-Control", "private, no-store")
	writer.Header().Set("Content-Disposition", fmt.Sprintf("attachment; filename=%q", documentFilename(content.Document)))
	writer.Header().Set("Content-Length", strconv.Itoa(len(content.Bytes)))
	writer.Header().Set("Content-Type", content.Document.ContentType)
	writer.WriteHeader(http.StatusOK)
	_, err := writer.Write(content.Bytes)
	return err
}

func documentFilename(document domain.Document) string {
	extension := ".bin"
	switch document.ContentType {
	case "application/pdf":
		extension = ".pdf"
	case "image/jpeg":
		extension = ".jpg"
	case "image/png":
		extension = ".png"
	}
	return string(document.Type) + extension
}

func writeReviewDecisionError(writer http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrRejectionReasonRequired):
		response.Error(writer, http.StatusUnprocessableEntity, "Add a reason for the rejection.")
	case errors.Is(err, domain.ErrRejectionReasonTooLong):
		response.Error(writer, http.StatusUnprocessableEntity, "Keep the reason under 500 characters.")
	case errors.Is(err, domain.ErrInvalidExpiryDate):
		response.Error(writer, http.StatusUnprocessableEntity, "Enter the expiry date as YYYY-MM-DD.")
	case errors.Is(err, domain.ErrExpiryDateInPast):
		response.Error(writer, http.StatusUnprocessableEntity, "This document has already expired.")
	default:
		response.Error(writer, http.StatusUnprocessableEntity, "invalid review status")
	}
}

func (handler *Handler) Reopen(writer http.ResponseWriter, request *http.Request) {
	documentID, err := documentID(request)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid document id")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	item, err := handler.service.Reopen(request.Context(), documentID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, NewDocumentResponse(item))
}

func (handler *Handler) RemindExpiry(writer http.ResponseWriter, request *http.Request) {
	documentID, err := documentID(request)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid document id")
		return
	}
	if !handler.ensureService(writer) {
		return
	}
	item, err := handler.service.RemindExpiry(request.Context(), documentID)
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, NewDocumentResponse(item))
}

func (handler *Handler) RemindDueExpiries(writer http.ResponseWriter, request *http.Request) {
	if !handler.ensureService(writer) {
		return
	}
	count, err := handler.service.RemindDueExpiries(request.Context())
	if err != nil {
		writeServiceError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, map[string]int{"reminded": count})
}

func writeServiceError(writer http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrRejectionReasonRequired):
		response.Error(writer, http.StatusUnprocessableEntity, "Add a reason for the rejection.")
	case errors.Is(err, domain.ErrNotReopenable):
		response.Error(writer, http.StatusConflict, "Only the latest rejected upload can be reopened.")
	case errors.Is(err, domain.ErrNoExpiryDate):
		response.Error(writer, http.StatusConflict, "Only approved documents with an expiry date can be reminded.")
	case errors.Is(err, domain.ErrInvalidDocumentType), errors.Is(err, domain.ErrInvalidDocument):
		response.Error(writer, http.StatusUnprocessableEntity, "The document request is invalid.")
	case errors.Is(err, domain.ErrUnsupportedContentType):
		response.Error(writer, http.StatusUnsupportedMediaType, "Only PDF, JPEG, and PNG documents are supported.")
	case errors.Is(err, domain.ErrUnreadablePhoto):
		response.Error(writer, http.StatusUnprocessableEntity, "The photo is damaged, cut off or too small to read. Take it again.")
	case errors.Is(err, domain.ErrDocumentLocked):
		response.Error(writer, http.StatusForbidden, "This document is approved and can no longer be changed.")
	case errors.Is(err, domain.ErrDocumentReused):
		response.Error(writer, http.StatusConflict, "This photo was already sent for another document.")
	case errors.Is(err, domain.ErrDocumentNotFound):
		response.Error(writer, http.StatusNotFound, "document not found")
	case errors.Is(err, domain.ErrDocumentFinalized):
		response.Error(writer, http.StatusConflict, "The document review is already finalized.")
	case errors.Is(err, domain.ErrDocumentCorrupt), errors.Is(err, app.ErrServiceUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "The document content is unavailable.")
	default:
		response.Error(writer, http.StatusInternalServerError, "The document service is temporarily unavailable.")
	}
}
