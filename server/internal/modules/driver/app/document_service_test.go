package app_test

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"image"
	"image/png"
	"net/http"
	"testing"
	"time"

	documentapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
)

var validPDF = []byte("%PDF-1.7\nprivate driver document")

func testContentTypeDetector([]byte) string { return "application/pdf" }

func newDocumentService(
	repository documentapp.DocumentStore,
	storage documentapp.ObjectStore,
	options ...documentapp.DocumentServiceOption,
) *documentapp.DocumentService {
	return documentapp.NewDocumentService(
		documentapp.DocumentServiceDependencies{Repository: repository, Storage: storage},
		options...,
	)
}

func TestDocumentUploadRequiresContentTypeDetector(t *testing.T) {
	service := newDocumentService(
		newDocumentRepositoryFake(),
		newDocumentStorageFake(),
		documentapp.WithMaxDocumentBytes(1024),
	)

	_, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if !errors.Is(err, documentapp.ErrServiceUnavailable) {
		t.Fatalf("error = %v, want unavailable service", err)
	}
}

type documentRepositoryFake struct {
	approved  *domain.ApprovedDriver
	documents map[int]domain.Document
	createErr error
	nextID    int
	verified  bool

	dueBy        time.Time
	remindBefore time.Time
}

func newDocumentRepositoryFake() *documentRepositoryFake {
	return &documentRepositoryFake{documents: make(map[int]domain.Document)}
}

func (repository *documentRepositoryFake) Create(_ context.Context, document domain.Document) (domain.Document, []string, error) {
	if repository.createErr != nil {
		return domain.Document{}, nil, repository.createErr
	}
	replaced := repository.removePending(document)
	repository.nextID++
	document.ID = repository.nextID
	document.CreatedAt = time.Now().UTC()
	repository.documents[document.ID] = document
	return document, replaced, nil
}

func (repository *documentRepositoryFake) removePending(document domain.Document) []string {
	var replaced []string
	for id, existing := range repository.documents {
		if existing.DriverID == document.DriverID && existing.Type == document.Type && existing.Status == domain.Pending {
			replaced = append(replaced, existing.StorageKey)
			delete(repository.documents, id)
		}
	}
	return replaced
}

func (repository *documentRepositoryFake) Get(_ context.Context, id int) (domain.Document, error) {
	document, ok := repository.documents[id]
	if !ok {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	return document, nil
}

func (repository *documentRepositoryFake) ListByDriver(
	_ context.Context,
	driverID int,
	limit int,
) ([]domain.Document, error) {
	items := make([]domain.Document, 0, limit)
	for _, document := range repository.documents {
		if document.DriverID == driverID && len(items) < limit {
			items = append(items, document)
		}
	}
	return items, nil
}

func (*documentRepositoryFake) DriverPhotoForPassenger(context.Context, int, int) (domain.Document, error) {
	return domain.Document{}, domain.ErrDocumentNotFound
}

func (repository *documentRepositoryFake) DriverStanding(context.Context, int) (domain.Standing, error) {
	return domain.Standing{Verified: repository.verified, CanGoOnline: repository.verified}, nil
}

func (repository *documentRepositoryFake) ListForReview(
	_ context.Context,
	status domain.Status,
	limit int,
	offset int,
) ([]domain.Document, error) {
	items := make([]domain.Document, 0, limit+1)
	for _, document := range repository.documents {
		if document.Status == status {
			items = append(items, document)
		}
	}
	if offset >= len(items) {
		return nil, nil
	}
	items = items[offset:]
	if len(items) > limit+1 {
		items = items[:limit+1]
	}
	return items, nil
}

func (repository *documentRepositoryFake) Review(
	_ context.Context,
	id int,
	reviewerID int,
	decision domain.ReviewDecision,
) (domain.Document, *domain.ApprovedDriver, error) {
	document, ok := repository.documents[id]
	if !ok {
		return domain.Document{}, nil, domain.ErrDocumentNotFound
	}
	if document.Status != domain.Pending {
		return domain.Document{}, nil, domain.ErrDocumentFinalized
	}
	now := time.Now().UTC()
	document.Status = decision.Status
	document.ReviewedAt = &now
	document.ReviewedBy = &reviewerID
	document.Reason = decision.Reason
	document.ExpiresOn = decision.ExpiresOn
	repository.documents[id] = document
	return document, repository.approved, nil
}

func (repository *documentRepositoryFake) Reopen(_ context.Context, id int) (domain.Document, error) {
	document, ok := repository.documents[id]
	if !ok {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	if document.Status != domain.Rejected {
		return domain.Document{}, domain.ErrNotReopenable
	}
	document.Status = domain.Pending
	document.ReviewedAt = nil
	document.ReviewedBy = nil
	document.Reason = ""
	repository.documents[id] = document
	return document, nil
}

func (repository *documentRepositoryFake) RemindExpiry(_ context.Context, id int, sentAt time.Time) (domain.Document, error) {
	document, ok := repository.documents[id]
	if !ok {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	if document.Status != domain.Approved || document.ExpiresOn == nil {
		return domain.Document{}, domain.ErrNoExpiryDate
	}
	document.RemindedAt = &sentAt
	repository.documents[id] = document
	return document, nil
}

func (repository *documentRepositoryFake) RemindDueExpiries(_ context.Context, window domain.ExpiryWindow) (int, error) {
	repository.dueBy, repository.remindBefore = window.DueBy, window.RemindBefore
	count := 0
	for id, document := range repository.documents {
		due := document.Status == domain.Approved && document.ExpiresOn != nil &&
			!document.ExpiresOn.Before(window.ExpiresFrom) && !document.ExpiresOn.After(window.DueBy)
		recentlyReminded := document.RemindedAt != nil && !document.RemindedAt.Before(window.RemindBefore)
		if due && !recentlyReminded {
			document.RemindedAt = &window.SentAt
			repository.documents[id] = document
			count++
		}
	}
	return count, nil
}

type documentStorageFake struct {
	objects         map[string][]byte
	deleted         []string
	readErr         error
	deleteHadWindow bool
	deleteCtxErr    error
}

func newDocumentStorageFake() *documentStorageFake {
	return &documentStorageFake{objects: make(map[string][]byte)}
}

func (storage *documentStorageFake) Store(_ context.Context, content []byte) (string, error) {
	key := fmt.Sprintf("v1/object-%d", len(storage.objects)+1)
	storage.objects[key] = append([]byte(nil), content...)
	return key, nil
}

func (storage *documentStorageFake) Read(_ context.Context, key string, maxBytes int64) ([]byte, error) {
	if storage.readErr != nil {
		return nil, storage.readErr
	}
	content, ok := storage.objects[key]
	if !ok {
		return nil, errors.New("object not found")
	}
	if int64(len(content)) > maxBytes {
		return nil, errors.New("object too large")
	}
	return append([]byte(nil), content...), nil
}

func (storage *documentStorageFake) Delete(ctx context.Context, key string) error {
	if ctx != nil {
		_, storage.deleteHadWindow = ctx.Deadline()
		storage.deleteCtxErr = ctx.Err()
	}
	delete(storage.objects, key)
	storage.deleted = append(storage.deleted, key)
	return nil
}

func TestUploadCreatesAnImmutablePendingRevision(t *testing.T) {
	repository := newDocumentRepositoryFake()
	storage := newDocumentStorageFake()
	service := newDocumentService(
		repository,
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)

	document, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}
	if document.Status != domain.Pending || document.Type != domain.DriverLicense {
		t.Fatalf("document = %#v", document)
	}
	if document.SizeBytes != int64(len(validPDF)) || len(document.ChecksumSHA256) != 64 {
		t.Fatalf("integrity metadata = %#v", document)
	}
	if got := storage.objects[document.StorageKey]; string(got) != string(validPDF) {
		t.Fatalf("stored content = %q", got)
	}
}

func TestNewUploadReplacesOnlyThePendingDocumentOfTheSameType(t *testing.T) {
	repository := newDocumentRepositoryFake()
	storage := newDocumentStorageFake()
	service := newDocumentService(
		repository,
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)
	ctx := context.Background()

	first, err := service.Upload(ctx, 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}
	other, err := service.Upload(ctx, 3, "vehicle_registration", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}
	second, err := service.Upload(ctx, 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}

	if _, err := repository.Get(ctx, first.ID); !errors.Is(err, domain.ErrDocumentNotFound) {
		t.Fatalf("first license after resubmission = %v, want removed", err)
	}
	for _, kept := range []domain.Document{other, second} {
		if _, err := repository.Get(ctx, kept.ID); err != nil {
			t.Fatalf("document %d was removed: %v", kept.ID, err)
		}
	}
	if len(storage.deleted) != 1 || storage.deleted[0] != first.StorageKey {
		t.Fatalf("deleted files = %v, want only %q", storage.deleted, first.StorageKey)
	}
	if !storage.deleteHadWindow || storage.deleteCtxErr != nil {
		t.Fatal("replaced file was not deleted within a bounded window")
	}
}

func TestUploadRejectsMismatchedContentBeforeStorage(t *testing.T) {
	storage := newDocumentStorageFake()
	service := newDocumentService(
		newDocumentRepositoryFake(),
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)

	_, err := service.Upload(context.Background(), 3, "driver_license", "image/png", validPDF)
	if !errors.Is(err, domain.ErrUnsupportedContentType) {
		t.Fatalf("error = %v", err)
	}
	if len(storage.objects) != 0 {
		t.Fatal("invalid content reached private storage")
	}
}

func TestUploadRemovesObjectWhenMetadataCreationFails(t *testing.T) {
	repository := newDocumentRepositoryFake()
	repository.createErr = errors.New("database unavailable")
	storage := newDocumentStorageFake()
	service := newDocumentService(
		repository,
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)

	_, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if err == nil || len(storage.deleted) != 1 || len(storage.objects) != 0 {
		t.Fatalf("error = %v, deleted = %v, objects = %v", err, storage.deleted, storage.objects)
	}
}

func TestDocumentContentEnforcesOwnershipAndIntegrity(t *testing.T) {
	repository := newDocumentRepositoryFake()
	storage := newDocumentStorageFake()
	service := newDocumentService(
		repository,
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)
	document, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}

	if _, err := service.DriverContent(context.Background(), 4, document.ID); !errors.Is(err, domain.ErrDocumentNotFound) {
		t.Fatalf("cross-driver error = %v", err)
	}
	stored := storage.objects[document.StorageKey]
	storage.objects[document.StorageKey] = stored[:len(stored)-1]
	if _, err := service.DriverContent(context.Background(), 3, document.ID); !errors.Is(err, domain.ErrDocumentCorrupt) {
		t.Fatalf("truncated content error = %v", err)
	}
}

func TestReviewCannotRewriteAFinalDecision(t *testing.T) {
	repository := newDocumentRepositoryFake()
	storage := newDocumentStorageFake()
	service := newDocumentService(
		repository,
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)
	document, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := service.Review(context.Background(), document.ID, 42, domain.ReviewDecision{Status: domain.Approved}); err != nil {
		t.Fatal(err)
	}
	_, err = service.Review(
		context.Background(),
		document.ID,
		42,
		domain.ReviewDecision{Status: domain.Rejected, Reason: "Blurry"},
	)
	if !errors.Is(err, domain.ErrDocumentFinalized) {
		t.Fatalf("second review error = %v", err)
	}
}

func TestUploadCleanupUsesBoundedDetachedContextAndReadPreservesCancellation(t *testing.T) {
	repository := newDocumentRepositoryFake()
	repository.createErr = errors.New("db failure")
	storage := newDocumentStorageFake()
	service := newDocumentService(
		repository,
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)

	canceledCtx, cancel := context.WithCancel(context.Background())
	cancel()
	if _, err := service.Upload(canceledCtx, 3, "driver_license", "application/pdf", validPDF); err == nil {
		t.Fatal("expected upload error when persistence fails")
	}
	if !storage.deleteHadWindow || storage.deleteCtxErr != nil {
		t.Fatalf("cleanup context hadDeadline=%t err=%v, want bounded non-canceled context", storage.deleteHadWindow, storage.deleteCtxErr)
	}

	repository.createErr = nil
	doc, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatalf("Upload() error = %v", err)
	}
	storage.readErr = context.Canceled
	_, err = service.DriverContent(context.Background(), 3, doc.ID)
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("DriverContent() error = %v, want context.Canceled", err)
	}
	if errors.Is(err, domain.ErrDocumentCorrupt) {
		t.Fatalf("context cancellation must not be reported as ErrDocumentCorrupt: %v", err)
	}

	storage.readErr = errors.New("minio timeout")
	_, err = service.DriverContent(context.Background(), 3, doc.ID)
	if !errors.Is(err, documentapp.ErrServiceUnavailable) {
		t.Fatalf("storage read error = %v, want ErrServiceUnavailable", err)
	}
	if errors.Is(err, domain.ErrDocumentCorrupt) {
		t.Fatalf("transient storage read error must not be reported as ErrDocumentCorrupt: %v", err)
	}
}

func TestFacePhotoUploadMustBeAPicture(t *testing.T) {
	storage := newDocumentStorageFake()
	service := newDocumentService(
		newDocumentRepositoryFake(),
		storage,
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)

	_, err := service.Upload(context.Background(), 3, "face_photo", "application/pdf", validPDF)
	if !errors.Is(err, domain.ErrUnsupportedContentType) {
		t.Fatalf("face photo as PDF error = %v, want ErrUnsupportedContentType", err)
	}
	if len(storage.objects) != 0 {
		t.Fatal("a rejected face photo must not be stored")
	}
}

func testPhoto(t *testing.T, side int) []byte {
	t.Helper()
	var buffer bytes.Buffer
	if err := png.Encode(&buffer, image.NewGray(image.Rect(0, 0, side, side))); err != nil {
		t.Fatal(err)
	}
	return buffer.Bytes()
}

func TestPhotoUploadsAreStoredWithoutHiddenData(t *testing.T) {
	storage := newDocumentStorageFake()
	service := newDocumentService(
		newDocumentRepositoryFake(),
		storage,
		documentapp.WithContentTypeDetector(http.DetectContentType),
	)
	picture := testPhoto(t, 480)

	document, err := service.Upload(t.Context(), 3, "face_photo", "image/png", append(bytes.Clone(picture), "hidden"...))
	if err != nil {
		t.Fatal(err)
	}
	checksum := sha256.Sum256(picture)
	if !bytes.Equal(storage.objects[document.StorageKey], picture) ||
		document.SizeBytes != int64(len(picture)) || document.ChecksumSHA256 != hex.EncodeToString(checksum[:]) {
		t.Fatalf("stored document = %#v, want only the picture", document)
	}
}

func TestUnreadablePhotosNeverReachStorage(t *testing.T) {
	storage := newDocumentStorageFake()
	service := newDocumentService(
		newDocumentRepositoryFake(),
		storage,
		documentapp.WithContentTypeDetector(http.DetectContentType),
	)
	picture := testPhoto(t, 480)
	for name, content := range map[string][]byte{
		"cut off": picture[:len(picture)-20], "too small": testPhoto(t, 200), "signature only": picture[:8],
	} {
		_, err := service.Upload(t.Context(), 3, "driver_license", "image/png", content)
		if !errors.Is(err, domain.ErrUnreadablePhoto) {
			t.Errorf("%s: error = %v, want an unreadable photo", name, err)
		}
	}
	if len(storage.objects) != 0 {
		t.Fatal("an unreadable photo reached private storage")
	}
}

func TestReusedPhotoIsRemovedFromStorage(t *testing.T) {
	repository := newDocumentRepositoryFake()
	repository.createErr = domain.ErrDocumentReused
	storage := newDocumentStorageFake()
	service := newDocumentService(repository, storage, documentapp.WithContentTypeDetector(http.DetectContentType))

	_, err := service.Upload(t.Context(), 3, "face_photo", "image/png", testPhoto(t, 480))
	if !errors.Is(err, domain.ErrDocumentReused) || len(storage.objects) != 0 {
		t.Fatalf("error = %v, stored files = %d", err, len(storage.objects))
	}
}

func TestStatusReportsDocumentsAndVerification(t *testing.T) {
	repository := newDocumentRepositoryFake()
	repository.verified = true
	service := newDocumentService(
		repository,
		newDocumentStorageFake(),
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
	)
	if _, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF); err != nil {
		t.Fatal(err)
	}

	verification, err := service.Status(context.Background(), 3)
	if err != nil {
		t.Fatal(err)
	}
	if !verification.Verified || len(verification.Documents) != 1 {
		t.Fatalf("verification = %#v, want one document and verified", verification)
	}
}

func TestRejectingNeedsAReasonAndReopenAndRemindersFollowTheDocumentState(t *testing.T) {
	repository := newDocumentRepositoryFake()
	now := time.Date(2026, 12, 15, 4, 0, 0, 0, time.UTC)
	service := newDocumentService(
		repository,
		newDocumentStorageFake(),
		documentapp.WithContentTypeDetector(testContentTypeDetector),
		documentapp.WithMaxDocumentBytes(1024),
		documentapp.WithClock(func() time.Time { return now }),
	)
	document, err := service.Upload(context.Background(), 3, "driver_license", "application/pdf", validPDF)
	if err != nil {
		t.Fatal(err)
	}

	if _, err := service.Review(context.Background(), document.ID, 42, domain.ReviewDecision{Status: domain.Rejected}); !errors.Is(err, domain.ErrRejectionReasonRequired) {
		t.Fatalf("reject without reason err = %v", err)
	}
	if _, err := service.RemindExpiry(context.Background(), document.ID); !errors.Is(err, domain.ErrNoExpiryDate) {
		t.Fatalf("remind pending err = %v", err)
	}
	if _, err := service.Review(context.Background(), document.ID, 42, domain.ReviewDecision{Status: domain.Rejected, Reason: "Blurry"}); err != nil {
		t.Fatal(err)
	}
	reopened, err := service.Reopen(context.Background(), document.ID)
	if err != nil || reopened.Status != domain.Pending || reopened.Reason != "" {
		t.Fatalf("reopened = %+v, %v", reopened, err)
	}

	expiresOn := now.AddDate(0, 0, 10)
	if _, err := service.Review(context.Background(), document.ID, 42, domain.ReviewDecision{Status: domain.Approved, ExpiresOn: &expiresOn}); err != nil {
		t.Fatal(err)
	}
	count, err := service.RemindDueExpiries(context.Background())
	if err != nil || count != 1 {
		t.Fatalf("due reminders = %d, %v", count, err)
	}
	if !repository.dueBy.Equal(now.Add(14*24*time.Hour)) || !repository.remindBefore.Equal(now.Add(-7*24*time.Hour)) {
		t.Fatalf("window = %v / %v", repository.dueBy, repository.remindBefore)
	}
	if count, _ := service.RemindDueExpiries(context.Background()); count != 0 {
		t.Fatalf("second run reminded %d again", count)
	}
	expired := now.AddDate(0, 0, -2)
	stored := repository.documents[document.ID]
	stored.ExpiresOn, stored.RemindedAt = &expired, nil
	repository.documents[document.ID] = stored
	if count, err := service.RemindUpcomingExpiries(context.Background()); err != nil || count != 0 {
		t.Fatalf("automatic reminders for an expired document = %d, %v", count, err)
	}
	stored.ExpiresOn = &expiresOn
	repository.documents[document.ID] = stored
	if count, err := service.RemindUpcomingExpiries(context.Background()); err != nil || count != 1 {
		t.Fatalf("automatic reminders for an upcoming expiry = %d, %v", count, err)
	}
	reminded, err := service.RemindExpiry(context.Background(), document.ID)
	if err != nil || reminded.RemindedAt == nil || !reminded.RemindedAt.Equal(now) {
		t.Fatalf("reminded = %+v, %v", reminded, err)
	}
}

type approvalNotifierFake struct {
	sent []domain.ApprovedDriver
	err  error
}

func (notifier *approvalNotifierFake) NotifyDriverApproved(_ context.Context, email, name string) error {
	notifier.sent = append(notifier.sent, domain.ApprovedDriver{Name: name, Email: email})
	return notifier.err
}

func TestReviewNotifiesTheDriverOnlyWhenTheRegistrationIsApproved(t *testing.T) {
	repository := newDocumentRepositoryFake()
	notifier := &approvalNotifierFake{err: errors.New("mail server is down")}
	service := documentapp.NewDocumentService(documentapp.DocumentServiceDependencies{
		Repository: repository, Storage: newDocumentStorageFake(), Approvals: notifier,
	})
	approve := func(id int) {
		t.Helper()
		repository.documents[id] = domain.Document{ID: id, DriverID: 7, Type: domain.DriverLicense, Status: domain.Pending}
		if _, err := service.Review(t.Context(), id, 42, domain.ReviewDecision{Status: domain.Approved}); err != nil {
			t.Fatalf("review %d: %v", id, err)
		}
	}

	approve(1)
	if len(notifier.sent) != 0 {
		t.Fatalf("notified after one document: %+v", notifier.sent)
	}
	repository.approved = &domain.ApprovedDriver{Name: "Juan D. Cruz", Email: "juan@example.test"}
	approve(2)
	if len(notifier.sent) != 1 || notifier.sent[0] != *repository.approved {
		t.Fatalf("notified = %+v, want the approved driver once", notifier.sent)
	}
}
