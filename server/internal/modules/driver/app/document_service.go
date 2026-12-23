package app

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"mime"
	"slices"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/photo"
)

type DocumentService struct {
	repository        DocumentStore
	storage           ObjectStore
	approvals         ApprovalNotifier
	detectContentType ContentTypeDetector
	maxDocumentBytes  int64
	now               func() time.Time
}

const (
	ExpiryReminderWindow   = 14 * 24 * time.Hour
	ExpiryReminderCooldown = 7 * 24 * time.Hour
)

var ErrServiceUnavailable = errors.New("driver document service is unavailable")

const (
	_pdfContentType                = "application/pdf"
	_defaultMaxDocumentBytes int64 = 10 << 20
	_documentCleanupTimeout        = 5 * time.Second
)

type DocumentServiceOption func(*DocumentService)

type ContentTypeDetector func([]byte) string

type DocumentServiceDependencies struct {
	Repository DocumentStore
	Storage    ObjectStore
	Approvals  ApprovalNotifier
}

func WithContentTypeDetector(detector ContentTypeDetector) DocumentServiceOption {
	return func(service *DocumentService) {
		if detector != nil {
			service.detectContentType = detector
		}
	}
}

func WithClock(now func() time.Time) DocumentServiceOption {
	return func(service *DocumentService) {
		if now != nil {
			service.now = now
		}
	}
}

func WithMaxDocumentBytes(limit int64) DocumentServiceOption {
	return func(service *DocumentService) {
		if limit > 0 {
			service.maxDocumentBytes = limit
		}
	}
}

func NewDocumentService(
	dependencies DocumentServiceDependencies,
	options ...DocumentServiceOption,
) *DocumentService {
	service := &DocumentService{
		repository:       dependencies.Repository,
		storage:          dependencies.Storage,
		approvals:        dependencies.Approvals,
		maxDocumentBytes: _defaultMaxDocumentBytes,
		now:              time.Now,
	}
	for _, option := range options {
		if option != nil {
			option(service)
		}
	}
	return service
}

func (service *DocumentService) MaxDocumentBytes() int64 {
	if service == nil || service.maxDocumentBytes <= 0 {
		return _defaultMaxDocumentBytes
	}
	return service.maxDocumentBytes
}

func (service *DocumentService) Upload(
	ctx context.Context,
	driverID int,
	rawType string,
	claimedContentType string,
	content []byte,
) (domain.Document, error) {
	if service == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	invalidDriverID := driverID <= 0
	invalidSize := len(content) == 0 || int64(len(content)) > service.maxDocumentBytes
	if invalidDriverID || invalidSize {
		return domain.Document{}, domain.ErrInvalidDocument
	}
	if service.repository == nil || service.storage == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	if service.detectContentType == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	documentType, err := domain.ParseType(rawType)
	if err != nil {
		return domain.Document{}, err
	}
	contentType, err := verifiedContentType(claimedContentType, content, service.detectContentType)
	if err != nil {
		return domain.Document{}, err
	}
	if !documentType.Accepts(contentType) {
		return domain.Document{}, domain.ErrUnsupportedContentType
	}
	if contentType != _pdfContentType {
		content, err = photo.Clean(content, contentType)
		if err != nil {
			return domain.Document{}, fmt.Errorf("%w: %w", domain.ErrUnreadablePhoto, err)
		}
	}
	checksum := sha256.Sum256(content)
	key, err := service.storage.Store(ctx, content)
	if err != nil {
		return domain.Document{}, fmt.Errorf("store private driver document: %w", err)
	}
	document, replacedKeys, err := service.repository.Create(ctx, domain.Document{
		DriverID:       driverID,
		Type:           documentType,
		StorageKey:     key,
		Status:         domain.Pending,
		ContentType:    contentType,
		SizeBytes:      int64(len(content)),
		ChecksumSHA256: hex.EncodeToString(checksum[:]),
	})
	if err == nil {
		service.deleteReplaced(ctx, replacedKeys)
		return document, nil
	}
	persistenceErr := fmt.Errorf("persist driver document metadata: %w", err)
	baseCtx := ctx
	if baseCtx == nil {
		baseCtx = context.Background()
	}
	cleanupCtx, cancelCleanup := context.WithTimeout(
		context.WithoutCancel(baseCtx),
		_documentCleanupTimeout,
	)
	cleanupErr := service.storage.Delete(cleanupCtx, key)
	cancelCleanup()
	if cleanupErr != nil {
		return domain.Document{}, errors.Join(
			persistenceErr,
			fmt.Errorf("remove orphaned driver document: %w", cleanupErr),
		)
	}
	return domain.Document{}, persistenceErr
}

func (service *DocumentService) deleteReplaced(ctx context.Context, keys []string) {
	if len(keys) == 0 {
		return
	}
	baseCtx := ctx
	if baseCtx == nil {
		baseCtx = context.Background()
	}
	cleanupCtx, cancel := context.WithTimeout(context.WithoutCancel(baseCtx), _documentCleanupTimeout)
	defer cancel()
	for _, key := range keys {
		if err := service.storage.Delete(cleanupCtx, key); err != nil {
			slog.WarnContext(cleanupCtx, "remove replaced driver document failed", "error", err)
		}
	}
}

func (service *DocumentService) Status(ctx context.Context, driverID int) (domain.Verification, error) {
	if service == nil {
		return domain.Verification{}, ErrServiceUnavailable
	}
	if driverID <= 0 {
		return domain.Verification{}, domain.ErrInvalidDocument
	}
	if service.repository == nil {
		return domain.Verification{}, ErrServiceUnavailable
	}
	documents, err := service.repository.ListByDriver(ctx, driverID, 20)
	if err != nil {
		return domain.Verification{}, fmt.Errorf("load driver document status: %w", err)
	}
	standing, err := service.repository.DriverStanding(ctx, driverID)
	if err != nil {
		return domain.Verification{}, fmt.Errorf("load driver verification: %w", err)
	}
	return domain.Verification{Documents: slices.Clone(documents), Standing: standing}, nil
}

func (service *DocumentService) ReviewQueue(
	ctx context.Context,
	status domain.Status,
	limit int,
	offset int,
) ([]domain.Document, error) {
	if service == nil {
		return nil, ErrServiceUnavailable
	}
	validStatus := status == domain.Pending || status == domain.Approved || status == domain.Rejected
	if !validStatus {
		return nil, domain.ErrInvalidDocument
	}
	invalidLimit := limit <= 0 || limit > 100
	invalidOffset := offset < 0
	if invalidLimit || invalidOffset {
		return nil, domain.ErrInvalidDocument
	}
	if service.repository == nil {
		return nil, ErrServiceUnavailable
	}
	documents, err := service.repository.ListForReview(
		ctx,
		status,
		limit,
		offset,
	)
	if err != nil {
		return nil, fmt.Errorf("load driver document review queue: %w", err)
	}
	return slices.Clone(documents), nil
}

func (service *DocumentService) Today() time.Time {
	if service == nil || service.now == nil {
		return time.Now()
	}
	return service.now()
}

func (service *DocumentService) Review(
	ctx context.Context,
	id int,
	reviewerID int,
	decision domain.ReviewDecision,
) (domain.Document, error) {
	if service == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	invalidIdentity := id <= 0 || reviewerID <= 0
	invalidStatus := decision.Status != domain.Approved && decision.Status != domain.Rejected
	if invalidIdentity || invalidStatus {
		return domain.Document{}, domain.ErrInvalidDocument
	}
	if decision.Status == domain.Rejected && strings.TrimSpace(decision.Reason) == "" {
		return domain.Document{}, domain.ErrRejectionReasonRequired
	}
	if service.repository == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	document, approved, err := service.repository.Review(ctx, id, reviewerID, decision)
	if err != nil {
		return domain.Document{}, fmt.Errorf("review driver document: %w", err)
	}
	if approved != nil && service.approvals != nil {
		if err := service.approvals.NotifyDriverApproved(ctx, approved.Email, approved.Name); err != nil {
			slog.WarnContext(ctx, "notify driver of registration approval failed", "driver_id", document.DriverID, "error", err)
		}
	}
	return document, nil
}

func (service *DocumentService) Reopen(ctx context.Context, id int) (domain.Document, error) {
	if service == nil || service.repository == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	if id <= 0 {
		return domain.Document{}, domain.ErrInvalidDocument
	}
	document, err := service.repository.Reopen(ctx, id)
	if err != nil {
		return domain.Document{}, fmt.Errorf("reopen driver document: %w", err)
	}
	return document, nil
}

func (service *DocumentService) RemindExpiry(ctx context.Context, id int) (domain.Document, error) {
	if service == nil || service.repository == nil {
		return domain.Document{}, ErrServiceUnavailable
	}
	if id <= 0 {
		return domain.Document{}, domain.ErrInvalidDocument
	}
	document, err := service.repository.RemindExpiry(ctx, id, service.Today().UTC())
	if err != nil {
		return domain.Document{}, fmt.Errorf("remind driver of document expiry: %w", err)
	}
	return document, nil
}

func (service *DocumentService) RemindDueExpiries(ctx context.Context) (int, error) {
	if service == nil || service.repository == nil {
		return 0, ErrServiceUnavailable
	}
	return service.remindExpiries(ctx, time.Time{})
}

func (service *DocumentService) RemindUpcomingExpiries(ctx context.Context) (int64, error) {
	if service == nil || service.repository == nil {
		return 0, ErrServiceUnavailable
	}
	count, err := service.remindExpiries(ctx, service.Today().UTC())
	return int64(count), err
}

func (service *DocumentService) remindExpiries(ctx context.Context, expiresFrom time.Time) (int, error) {
	now := service.Today().UTC()
	count, err := service.repository.RemindDueExpiries(ctx, domain.ExpiryWindow{
		ExpiresFrom:  expiresFrom,
		DueBy:        now.Add(ExpiryReminderWindow),
		RemindBefore: now.Add(-ExpiryReminderCooldown),
		SentAt:       now,
	})
	if err != nil {
		return 0, fmt.Errorf("remind drivers of document expiry: %w", err)
	}
	return count, nil
}

func (service *DocumentService) DriverContent(ctx context.Context, driverID, documentID int) (domain.Content, error) {
	if service == nil || service.repository == nil || service.storage == nil {
		return domain.Content{}, ErrServiceUnavailable
	}
	document, err := service.repository.Get(ctx, documentID)
	if err != nil {
		return domain.Content{}, fmt.Errorf("load driver document: %w", err)
	}
	if driverID <= 0 || document.DriverID != driverID {
		return domain.Content{}, domain.ErrDocumentNotFound
	}
	return service.readContent(ctx, document)
}

func (service *DocumentService) DriverPhoto(ctx context.Context, driverID, passengerID int) (domain.Content, error) {
	if service == nil || service.repository == nil || service.storage == nil {
		return domain.Content{}, ErrServiceUnavailable
	}
	if driverID <= 0 || passengerID <= 0 {
		return domain.Content{}, domain.ErrDocumentNotFound
	}
	photo, err := service.repository.DriverPhotoForPassenger(ctx, driverID, passengerID)
	if err != nil {
		return domain.Content{}, fmt.Errorf("load driver photo: %w", err)
	}
	return service.readContent(ctx, photo)
}

func (service *DocumentService) AdminContent(ctx context.Context, documentID int) (domain.Content, error) {
	if service == nil || service.repository == nil || service.storage == nil {
		return domain.Content{}, ErrServiceUnavailable
	}
	document, err := service.repository.Get(ctx, documentID)
	if err != nil {
		return domain.Content{}, fmt.Errorf("load driver document: %w", err)
	}
	return service.readContent(ctx, document)
}

func (service *DocumentService) readContent(ctx context.Context, document domain.Document) (domain.Content, error) {
	if service.detectContentType == nil {
		return domain.Content{}, ErrServiceUnavailable
	}
	content, err := service.storage.Read(ctx, document.StorageKey, service.maxDocumentBytes)
	if err != nil {
		if errors.Is(err, context.Canceled) || errors.Is(err, context.DeadlineExceeded) {
			return domain.Content{}, fmt.Errorf("read private driver document: %w", err)
		}
		return domain.Content{}, errors.Join(
			ErrServiceUnavailable,
			fmt.Errorf("read private driver document: %w", err),
		)
	}
	if len(content) == 0 || int64(len(content)) > service.maxDocumentBytes {
		return domain.Content{}, domain.ErrDocumentCorrupt
	}
	detectedType, err := verifiedContentType(document.ContentType, content, service.detectContentType)
	if err != nil {
		if document.ContentType != "" && document.ContentType != "application/octet-stream" {
			return domain.Content{}, domain.ErrDocumentCorrupt
		}
		detectedType, err = verifiedContentType(
			service.detectContentType(content),
			content,
			service.detectContentType,
		)
		if err != nil {
			return domain.Content{}, domain.ErrDocumentCorrupt
		}
	}
	if document.SizeBytes > 0 && document.SizeBytes != int64(len(content)) {
		return domain.Content{}, domain.ErrDocumentCorrupt
	}
	// The object store verifies the upload checksum; this layer checks size and type.
	document.ContentType = detectedType
	document.SizeBytes = int64(len(content))
	return domain.Content{Document: document, Bytes: content}, nil
}

func verifiedContentType(
	claimed string,
	content []byte,
	detectContentType ContentTypeDetector,
) (string, error) {
	claimedType, _, err := mime.ParseMediaType(strings.TrimSpace(claimed))
	if err != nil {
		return "", domain.ErrUnsupportedContentType
	}
	detectedType := detectContentType(content)
	if !isAllowedContentType(detectedType) || claimedType != detectedType {
		return "", domain.ErrUnsupportedContentType
	}
	return detectedType, nil
}

func isAllowedContentType(contentType string) bool {
	switch contentType {
	case _pdfContentType, "image/jpeg", "image/png":
		return true
	default:
		return false
	}
}
