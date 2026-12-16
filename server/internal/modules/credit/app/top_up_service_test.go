package app

import (
	"context"
	"errors"
	"net/http"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
)

var pngBytes = []byte("\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")

type fakeObjects struct {
	stored  [][]byte
	deleted []string
	content map[string][]byte
}

func (objects *fakeObjects) Store(_ context.Context, content []byte) (string, error) {
	objects.stored = append(objects.stored, content)
	key := "key-" + string(rune('a'+len(objects.stored)-1))
	if objects.content == nil {
		objects.content = map[string][]byte{}
	}
	objects.content[key] = content
	return key, nil
}

func (objects *fakeObjects) Read(_ context.Context, key string, _ int64) ([]byte, error) {
	content, ok := objects.content[key]
	if !ok {
		return nil, errors.New("missing object")
	}
	return content, nil
}

func (objects *fakeObjects) Delete(_ context.Context, key string) error {
	objects.deleted = append(objects.deleted, key)
	return nil
}

type fakeTopUpStore struct {
	details        domain.PaymentDetails
	detailsErr     error
	createErrs     []error
	created        []NewTopUp
	replacedKey    string
	savedQR        *StoredImage
	reviewed       domain.TopUpDecision
	reviewErr      error
	adminTopUp     domain.TopUp
	adminTopUpsGot AdminTopUpQuery
}

func (store *fakeTopUpStore) PaymentDetails(context.Context) (domain.PaymentDetails, error) {
	return store.details, store.detailsErr
}

func (store *fakeTopUpStore) SavePaymentDetails(
	_ context.Context,
	input domain.PaymentDetailsInput,
	qr *StoredImage,
	_ int,
	at time.Time,
) (string, error) {
	store.savedQR = qr
	store.details = domain.PaymentDetails{BankName: input.BankName, UpdatedAt: at}
	store.detailsErr = nil
	return store.replacedKey, nil
}

func (store *fakeTopUpStore) CreateTopUp(_ context.Context, topUp NewTopUp) (domain.TopUp, error) {
	store.created = append(store.created, topUp)
	if len(store.createErrs) > 0 {
		err := store.createErrs[0]
		store.createErrs = store.createErrs[1:]
		if err != nil {
			return domain.TopUp{}, err
		}
	}
	return domain.TopUp{ID: 9, Reference: topUp.Reference, Amount: topUp.Request.Amount, Status: domain.TopUpPending}, nil
}

func (store *fakeTopUpStore) DriverTopUps(context.Context, int, int64, int) ([]domain.TopUp, error) {
	return nil, nil
}

func (store *fakeTopUpStore) AdminTopUps(_ context.Context, query AdminTopUpQuery) ([]domain.TopUp, error) {
	store.adminTopUpsGot = query
	return nil, nil
}

func (store *fakeTopUpStore) AdminTopUp(context.Context, int64) (domain.TopUp, error) {
	return store.adminTopUp, nil
}

func (store *fakeTopUpStore) ReviewTopUp(_ context.Context, _ int64, _ int, decision domain.TopUpDecision, _ time.Time) error {
	store.reviewed = decision
	return store.reviewErr
}

func newTestTopUpService(store *fakeTopUpStore, objects *fakeObjects, references ...string) *TopUpService {
	return NewTopUpService(store, objects, http.DetectContentType, WithReferenceGenerator(func() (string, error) {
		reference := references[0]
		references = references[1:]
		return reference, nil
	}))
}

func TestRequestTopUpStoresProofAndRetriesTakenReferences(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{createErrs: []error{ErrReferenceTaken, nil}}
	objects := &fakeObjects{}
	service := newTestTopUpService(store, objects, "TU-AAAAAAAA", "TU-BBBBBBBB")
	request, _ := domain.NewTopUpRequest(7, 200, "")

	topUp, err := service.RequestTopUp(context.Background(), request, "image/png", pngBytes)
	if err != nil {
		t.Fatal(err)
	}
	if topUp.Reference != "TU-BBBBBBBB" || len(objects.stored) != 1 || len(store.created) != 2 {
		t.Fatalf("topUp %+v stored %d created %d", topUp, len(objects.stored), len(store.created))
	}
	if store.created[1].Proof.StorageKey != "key-a" || store.created[1].Proof.ContentType != "image/png" {
		t.Fatalf("proof = %+v", store.created[1].Proof)
	}
}

func TestRequestTopUpRemovesProofWhenItIsRefused(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{createErrs: []error{domain.ErrTooManyPendingTopUps}}
	objects := &fakeObjects{}
	service := newTestTopUpService(store, objects, "TU-AAAAAAAA")
	request, _ := domain.NewTopUpRequest(7, 200, "")

	_, err := service.RequestTopUp(context.Background(), request, "image/png", pngBytes)
	if !errors.Is(err, domain.ErrTooManyPendingTopUps) {
		t.Fatalf("error = %v, want ErrTooManyPendingTopUps", err)
	}
	if len(objects.deleted) != 1 || objects.deleted[0] != "key-a" {
		t.Fatalf("deleted = %v", objects.deleted)
	}
}

func TestRequestTopUpRefusesWhenPaymentDetailsAreMissing(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{detailsErr: domain.ErrPaymentDetailsMissing}
	objects := &fakeObjects{}
	request, _ := domain.NewTopUpRequest(7, 200, "")

	_, err := newTestTopUpService(store, objects).RequestTopUp(context.Background(), request, "image/png", pngBytes)
	if !errors.Is(err, domain.ErrPaymentDetailsMissing) || len(objects.stored) != 0 {
		t.Fatalf("error = %v stored = %d", err, len(objects.stored))
	}
}

func TestRequestTopUpChecksTheImageType(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{}
	objects := &fakeObjects{}
	service := newTestTopUpService(store, objects)
	request, _ := domain.NewTopUpRequest(7, 200, "")

	if _, err := service.RequestTopUp(context.Background(), request, "image/jpeg", pngBytes); !errors.Is(err, domain.ErrUnsupportedImage) {
		t.Fatalf("mismatched type error = %v", err)
	}
	if _, err := service.RequestTopUp(context.Background(), request, "application/pdf", []byte("%PDF-1.7")); !errors.Is(err, domain.ErrUnsupportedImage) {
		t.Fatalf("pdf error = %v", err)
	}
	if _, err := service.RequestTopUp(context.Background(), request, "image/png", nil); !errors.Is(err, domain.ErrInvalidImage) {
		t.Fatalf("empty image error = %v", err)
	}
	if len(objects.stored) != 0 {
		t.Fatalf("stored %d refused images", len(objects.stored))
	}
}

func TestSavePaymentDetailsRemovesTheReplacedQRCode(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{replacedKey: "old-qr"}
	objects := &fakeObjects{}
	input, _ := domain.NewPaymentDetailsInput("BDO", "Drive Ops", "0012")

	details, err := newTestTopUpService(store, objects).SavePaymentDetails(context.Background(), 3, input, "image/png", pngBytes)
	if err != nil {
		t.Fatal(err)
	}
	if details.BankName != "BDO" || store.savedQR == nil || store.savedQR.StorageKey != "key-a" {
		t.Fatalf("details %+v saved %+v", details, store.savedQR)
	}
	if len(objects.deleted) != 1 || objects.deleted[0] != "old-qr" {
		t.Fatalf("deleted = %v", objects.deleted)
	}
}

func TestSavePaymentDetailsKeepsTheQRCodeWhenNoneIsSent(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{}
	objects := &fakeObjects{}
	input, _ := domain.NewPaymentDetailsInput("BDO", "Drive Ops", "0012")

	if _, err := newTestTopUpService(store, objects).SavePaymentDetails(context.Background(), 3, input, "", nil); err != nil {
		t.Fatal(err)
	}
	if store.savedQR != nil || len(objects.stored) != 0 || len(objects.deleted) != 0 {
		t.Fatalf("saved %+v stored %d deleted %v", store.savedQR, len(objects.stored), objects.deleted)
	}
}

func TestReviewPassesTheDecisionAndReturnsTheTopUp(t *testing.T) {
	t.Parallel()

	store := &fakeTopUpStore{adminTopUp: domain.TopUp{ID: 9, Status: domain.TopUpApproved}}
	topUp, err := newTestTopUpService(store, &fakeObjects{}).Review(context.Background(), 9, 3, domain.ApproveTopUp())
	if err != nil || topUp.Status != domain.TopUpApproved || store.reviewed.Status != domain.TopUpApproved {
		t.Fatalf("Review() = %+v, %v; reviewed %+v", topUp, err, store.reviewed)
	}

	store.reviewErr = domain.ErrTopUpAlreadyReviewed
	if _, err := newTestTopUpService(store, &fakeObjects{}).Review(context.Background(), 9, 3, domain.ApproveTopUp()); !errors.Is(err, domain.ErrTopUpAlreadyReviewed) {
		t.Fatalf("second review error = %v", err)
	}
}

func TestProofIsReadBackAsAnImage(t *testing.T) {
	t.Parallel()

	objects := &fakeObjects{content: map[string][]byte{"proof": pngBytes}}
	store := &fakeTopUpStore{adminTopUp: domain.TopUp{ID: 9, ProofStorageKey: "proof", ProofContentType: "image/png"}}

	image, err := newTestTopUpService(store, objects).Proof(context.Background(), 9)
	if err != nil || image.ContentType != "image/png" || len(image.Bytes) != len(pngBytes) {
		t.Fatalf("Proof() = %q, %d bytes, %v", image.ContentType, len(image.Bytes), err)
	}

	store.adminTopUp.ProofStorageKey = "missing"
	if _, err := newTestTopUpService(store, objects).Proof(context.Background(), 9); !errors.Is(err, domain.ErrProofUnavailable) {
		t.Fatalf("missing proof error = %v", err)
	}
}
