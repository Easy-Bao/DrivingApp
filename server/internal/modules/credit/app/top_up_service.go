package app

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"mime"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
)

const (
	DefaultMaxImageBytes  int64 = 5 << 20
	DefaultTopUpPageSize        = 20
	MaxTopUpPageSize            = 50
	AdminTopUpPageSize          = 50
	_referenceAttempts          = 4
	_objectCleanupTimeout       = 5 * time.Second
)

var ErrReferenceTaken = errors.New("top-up reference is already taken")

type ObjectStore interface {
	Store(ctx context.Context, content []byte) (string, error)
	Read(ctx context.Context, key string, maxBytes int64) ([]byte, error)
	Delete(ctx context.Context, key string) error
}

type ContentTypeDetector func([]byte) string

type StoredImage struct {
	StorageKey  string
	ContentType string
}

type Image struct {
	ContentType string
	Bytes       []byte
}

type NewTopUp struct {
	Request   domain.TopUpRequest
	Reference string
	Proof     StoredImage
}

type AdminTopUpQuery struct {
	Status   domain.TopUpStatus
	Search   string
	BeforeID int64
	Limit    int
}

type TopUpStore interface {
	PaymentDetails(ctx context.Context) (domain.PaymentDetails, error)
	SavePaymentDetails(
		ctx context.Context,
		input domain.PaymentDetailsInput,
		qr *StoredImage,
		adminID int,
		at time.Time,
	) (replacedQRKey string, err error)
	CreateTopUp(ctx context.Context, topUp NewTopUp) (domain.TopUp, error)
	DriverTopUps(ctx context.Context, driverID int, beforeID int64, limit int) ([]domain.TopUp, error)
	AdminTopUps(ctx context.Context, query AdminTopUpQuery) ([]domain.TopUp, error)
	AdminTopUp(ctx context.Context, id int64) (domain.TopUp, error)
	ReviewTopUp(ctx context.Context, id int64, adminID int, decision domain.TopUpDecision, at time.Time) error
}

type TopUpService struct {
	store             TopUpStore
	storage           ObjectStore
	detectContentType ContentTypeDetector
	maxImageBytes     int64
	newReference      func() (string, error)
	now               func() time.Time
}

type TopUpServiceOption func(*TopUpService)

func WithTopUpClock(now func() time.Time) TopUpServiceOption {
	return func(service *TopUpService) {
		if now != nil {
			service.now = now
		}
	}
}

func WithReferenceGenerator(generate func() (string, error)) TopUpServiceOption {
	return func(service *TopUpService) {
		if generate != nil {
			service.newReference = generate
		}
	}
}

func WithMaxImageBytes(limit int64) TopUpServiceOption {
	return func(service *TopUpService) {
		if limit > 0 {
			service.maxImageBytes = limit
		}
	}
}

func NewTopUpService(
	store TopUpStore,
	storage ObjectStore,
	detectContentType ContentTypeDetector,
	options ...TopUpServiceOption,
) *TopUpService {
	service := &TopUpService{
		store:             store,
		storage:           storage,
		detectContentType: detectContentType,
		maxImageBytes:     DefaultMaxImageBytes,
		newReference:      domain.NewTopUpReference,
		now:               time.Now,
	}
	for _, option := range options {
		if option != nil {
			option(service)
		}
	}
	return service
}

func (service *TopUpService) ready() bool {
	return service != nil && service.store != nil && service.storage != nil && service.detectContentType != nil
}

func (service *TopUpService) MaxImageBytes() int64 {
	if service == nil || service.maxImageBytes <= 0 {
		return DefaultMaxImageBytes
	}
	return service.maxImageBytes
}

func (service *TopUpService) PaymentDetails(ctx context.Context) (domain.PaymentDetails, error) {
	if !service.ready() {
		return domain.PaymentDetails{}, ErrServiceUnavailable
	}
	details, err := service.store.PaymentDetails(ctx)
	if err != nil {
		return domain.PaymentDetails{}, fmt.Errorf("load top-up payment details: %w", err)
	}
	return details, nil
}

func (service *TopUpService) PaymentQRCode(ctx context.Context) (Image, error) {
	details, err := service.PaymentDetails(ctx)
	if err != nil {
		return Image{}, err
	}
	image, err := service.readImage(ctx, details.QRStorageKey, details.QRContentType)
	if err != nil {
		return Image{}, errors.Join(domain.ErrPaymentQRCodeUnavailable, err)
	}
	return image, nil
}

func (service *TopUpService) SavePaymentDetails(
	ctx context.Context,
	adminID int,
	input domain.PaymentDetailsInput,
	qrContentType string,
	qrContent []byte,
) (domain.PaymentDetails, error) {
	if !service.ready() {
		return domain.PaymentDetails{}, ErrServiceUnavailable
	}
	if adminID <= 0 {
		return domain.PaymentDetails{}, domain.ErrInvalidPaymentDetails
	}
	var stored *StoredImage
	if len(qrContent) > 0 {
		image, err := service.storeImage(ctx, qrContentType, qrContent)
		if err != nil {
			return domain.PaymentDetails{}, err
		}
		stored = &image
	}
	replacedKey, err := service.store.SavePaymentDetails(ctx, input, stored, adminID, service.now().UTC())
	if err != nil {
		if stored != nil {
			service.deleteObject(ctx, stored.StorageKey, "remove unused payment QR code")
		}
		return domain.PaymentDetails{}, fmt.Errorf("save top-up payment details: %w", err)
	}
	if replacedKey != "" && stored != nil && replacedKey != stored.StorageKey {
		service.deleteObject(ctx, replacedKey, "remove replaced payment QR code")
	}
	return service.PaymentDetails(ctx)
}

func (service *TopUpService) RequestTopUp(
	ctx context.Context,
	request domain.TopUpRequest,
	proofContentType string,
	proof []byte,
) (domain.TopUp, error) {
	if !service.ready() {
		return domain.TopUp{}, ErrServiceUnavailable
	}
	if _, err := service.store.PaymentDetails(ctx); err != nil {
		return domain.TopUp{}, fmt.Errorf("load top-up payment details: %w", err)
	}
	stored, err := service.storeImage(ctx, proofContentType, proof)
	if err != nil {
		return domain.TopUp{}, err
	}
	topUp, err := service.createWithReference(ctx, request, stored)
	if err != nil {
		service.deleteObject(ctx, stored.StorageKey, "remove unused top-up proof")
		return domain.TopUp{}, err
	}
	return topUp, nil
}

func (service *TopUpService) createWithReference(
	ctx context.Context,
	request domain.TopUpRequest,
	proof StoredImage,
) (domain.TopUp, error) {
	for range _referenceAttempts {
		reference, err := service.newReference()
		if err != nil {
			return domain.TopUp{}, fmt.Errorf("generate top-up reference: %w", err)
		}
		topUp, err := service.store.CreateTopUp(ctx, NewTopUp{Request: request, Reference: reference, Proof: proof})
		if errors.Is(err, ErrReferenceTaken) {
			continue
		}
		if err != nil {
			return domain.TopUp{}, fmt.Errorf("record top-up: %w", err)
		}
		return topUp, nil
	}
	return domain.TopUp{}, domain.ErrTopUpReferenceExhausted
}

type TopUpPage struct {
	TopUps       []domain.TopUp
	NextBeforeID int64
}

func (service *TopUpService) DriverTopUps(ctx context.Context, driverID int, beforeID int64, limit int) (TopUpPage, error) {
	if !service.ready() {
		return TopUpPage{}, ErrServiceUnavailable
	}
	if limit <= 0 {
		limit = DefaultTopUpPageSize
	}
	limit = min(limit, MaxTopUpPageSize)
	topUps, err := service.store.DriverTopUps(ctx, driverID, max(beforeID, 0), limit+1)
	if err != nil {
		return TopUpPage{}, fmt.Errorf("list driver top-ups: %w", err)
	}
	return newTopUpPage(topUps, limit), nil
}

func (service *TopUpService) AdminTopUps(
	ctx context.Context,
	status domain.TopUpStatus,
	search string,
	beforeID int64,
) (TopUpPage, error) {
	if !service.ready() {
		return TopUpPage{}, ErrServiceUnavailable
	}
	topUps, err := service.store.AdminTopUps(ctx, AdminTopUpQuery{
		Status:   status,
		Search:   search,
		BeforeID: max(beforeID, 0),
		Limit:    AdminTopUpPageSize + 1,
	})
	if err != nil {
		return TopUpPage{}, fmt.Errorf("list top-ups for review: %w", err)
	}
	return newTopUpPage(topUps, AdminTopUpPageSize), nil
}

func newTopUpPage(topUps []domain.TopUp, limit int) TopUpPage {
	page := TopUpPage{TopUps: topUps}
	if len(topUps) > limit {
		page.TopUps = topUps[:limit]
		page.NextBeforeID = page.TopUps[limit-1].ID
	}
	return page
}

func (service *TopUpService) AdminTopUp(ctx context.Context, id int64) (domain.TopUp, error) {
	if !service.ready() {
		return domain.TopUp{}, ErrServiceUnavailable
	}
	if id <= 0 {
		return domain.TopUp{}, domain.ErrTopUpNotFound
	}
	topUp, err := service.store.AdminTopUp(ctx, id)
	if err != nil {
		return domain.TopUp{}, fmt.Errorf("load top-up: %w", err)
	}
	return topUp, nil
}

func (service *TopUpService) Proof(ctx context.Context, id int64) (Image, error) {
	topUp, err := service.AdminTopUp(ctx, id)
	if err != nil {
		return Image{}, err
	}
	image, err := service.readImage(ctx, topUp.ProofStorageKey, topUp.ProofContentType)
	if err != nil {
		return Image{}, errors.Join(domain.ErrProofUnavailable, err)
	}
	return image, nil
}

func (service *TopUpService) Review(
	ctx context.Context,
	id int64,
	adminID int,
	decision domain.TopUpDecision,
) (domain.TopUp, error) {
	if !service.ready() {
		return domain.TopUp{}, ErrServiceUnavailable
	}
	if id <= 0 {
		return domain.TopUp{}, domain.ErrTopUpNotFound
	}
	if adminID <= 0 || (decision.Status != domain.TopUpApproved && decision.Status != domain.TopUpRejected) {
		return domain.TopUp{}, domain.ErrInvalidTopUpStatus
	}
	if err := service.store.ReviewTopUp(ctx, id, adminID, decision, service.now().UTC()); err != nil {
		return domain.TopUp{}, fmt.Errorf("review top-up: %w", err)
	}
	return service.AdminTopUp(ctx, id)
}

func (service *TopUpService) storeImage(ctx context.Context, claimedType string, content []byte) (StoredImage, error) {
	if len(content) == 0 || int64(len(content)) > service.MaxImageBytes() {
		return StoredImage{}, domain.ErrInvalidImage
	}
	contentType, err := service.verifiedImageType(claimedType, content)
	if err != nil {
		return StoredImage{}, err
	}
	key, err := service.storage.Store(ctx, content)
	if err != nil {
		return StoredImage{}, fmt.Errorf("store private image: %w", err)
	}
	return StoredImage{StorageKey: key, ContentType: contentType}, nil
}

func (service *TopUpService) readImage(ctx context.Context, key, contentType string) (Image, error) {
	content, err := service.storage.Read(ctx, key, service.MaxImageBytes())
	if err != nil {
		return Image{}, fmt.Errorf("read private image: %w", err)
	}
	if len(content) == 0 {
		return Image{}, domain.ErrInvalidImage
	}
	detected, err := service.verifiedImageType(contentType, content)
	if err != nil {
		return Image{}, err
	}
	return Image{ContentType: detected, Bytes: content}, nil
}

func (service *TopUpService) verifiedImageType(claimed string, content []byte) (string, error) {
	claimedType, _, err := mime.ParseMediaType(strings.TrimSpace(claimed))
	if err != nil {
		return "", domain.ErrUnsupportedImage
	}
	detected := service.detectContentType(content)
	if !domain.AllowedImageType(detected) || claimedType != detected {
		return "", domain.ErrUnsupportedImage
	}
	return detected, nil
}

func (service *TopUpService) deleteObject(ctx context.Context, key, message string) {
	if key == "" {
		return
	}
	cleanupCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), _objectCleanupTimeout)
	defer cancel()
	if err := service.storage.Delete(cleanupCtx, key); err != nil {
		slog.WarnContext(cleanupCtx, message+" failed", "error", err)
	}
}
