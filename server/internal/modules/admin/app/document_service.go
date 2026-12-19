package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const (
	DocumentListLimit    = 200
	ExpiringDocumentDays = 60
)

type DocumentReader interface {
	DriverDocuments(
		ctx context.Context,
		view domain.DocumentView,
		expiringBy time.Time,
		limit int,
	) ([]domain.DriverDocument, error)
}

type DocumentService struct {
	reader DocumentReader
	now    func() time.Time
}

func NewDocumentService(reader DocumentReader) *DocumentService {
	return &DocumentService{reader: reader, now: time.Now}
}

func (service *DocumentService) WithClock(now func() time.Time) *DocumentService {
	service.now = now
	return service
}

func (service *DocumentService) List(
	ctx context.Context,
	view domain.DocumentView,
) ([]domain.DriverDocument, bool, error) {
	if service == nil || service.reader == nil {
		return nil, false, fmt.Errorf("list driver documents: %w", errStoreNotConfigured)
	}
	expiringBy := service.now().UTC().AddDate(0, 0, ExpiringDocumentDays)
	documents, err := service.reader.DriverDocuments(ctx, view, expiringBy, DocumentListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list driver documents: %w", err)
	}
	items, more := trimPage(documents, DocumentListLimit)
	return items, more, nil
}
