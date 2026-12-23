//go:build integration

package driver_test

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/domain"
)

var validPDF = []byte("%PDF-1.7\nprivate driver document")

type documentRepositoryFake struct {
	documents map[int]domain.Document
}

func newDocumentRepositoryFake() *documentRepositoryFake {
	return &documentRepositoryFake{documents: make(map[int]domain.Document)}
}

func (repository *documentRepositoryFake) Create(_ context.Context, document domain.Document) (domain.Document, []string, error) {
	document.ID = len(repository.documents) + 1
	document.CreatedAt = time.Now().UTC()
	repository.documents[document.ID] = document
	return document, nil, nil
}

func (repository *documentRepositoryFake) Get(_ context.Context, id int) (domain.Document, error) {
	document, ok := repository.documents[id]
	if !ok {
		return domain.Document{}, domain.ErrDocumentNotFound
	}
	return document, nil
}

func (*documentRepositoryFake) DriverPhotoForPassenger(context.Context, int, int) (domain.Document, error) {
	return domain.Document{}, domain.ErrDocumentNotFound
}

func (repository *documentRepositoryFake) DriverStanding(context.Context, int) (domain.Standing, error) {
	return domain.Standing{Verified: false, CanGoOnline: false}, nil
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
	return document, nil, nil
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

func (repository *documentRepositoryFake) RemindDueExpiries(context.Context, time.Time, time.Time, time.Time) (int, error) {
	return 0, nil
}

type documentStorageFake struct {
	objects map[string][]byte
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
	content, ok := storage.objects[key]
	if !ok {
		return nil, errors.New("object not found")
	}
	if int64(len(content)) > maxBytes {
		return nil, errors.New("object too large")
	}
	return append([]byte(nil), content...), nil
}

func (storage *documentStorageFake) Delete(_ context.Context, key string) error {
	delete(storage.objects, key)
	return nil
}
