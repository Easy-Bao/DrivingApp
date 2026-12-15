package http

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type documentReaderStub struct {
	view       domain.DocumentView
	expiringBy time.Time
	limit      int
	count      int
}

func (stub *documentReaderStub) DriverDocuments(
	_ context.Context,
	view domain.DocumentView,
	expiringBy time.Time,
	limit int,
) ([]domain.DriverDocument, error) {
	stub.view, stub.expiringBy, stub.limit = view, expiringBy, limit
	expires := time.Date(2027, 1, 31, 0, 0, 0, 0, time.UTC)
	documents := make([]domain.DriverDocument, stub.count)
	for index := range documents {
		documents[index] = domain.DriverDocument{
			ID:          index + 1,
			DriverName:  "Driver",
			Type:        "driver_license",
			Status:      "approved",
			SubmittedAt: time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC),
			ExpiresOn:   &expires,
		}
	}
	return documents, nil
}

func TestDriverDocumentsValidatesTheViewAndCapsTheList(t *testing.T) {
	now := time.Date(2026, 12, 15, 4, 0, 0, 0, time.UTC)
	stub := &documentReaderStub{count: adminapp.DocumentListLimit + 1}
	handler := NewHandler(Services{
		Documents: adminapp.NewDocumentService(stub).WithClock(func() time.Time { return now }),
	})

	bad := httptest.NewRecorder()
	handler.DriverDocuments(bad, httptest.NewRequest(http.MethodGet, "/api/v1/admin/documents/queue?view=approved", nil))
	if bad.Code != http.StatusBadRequest {
		t.Fatalf("unknown view status = %d", bad.Code)
	}

	writer := httptest.NewRecorder()
	handler.DriverDocuments(writer, httptest.NewRequest(http.MethodGet, "/api/v1/admin/documents/queue?view=expiring", nil))
	if writer.Code != http.StatusOK {
		t.Fatalf("status = %d", writer.Code)
	}
	if stub.view != domain.DocumentsExpiring || stub.limit != adminapp.DocumentListLimit+1 ||
		!stub.expiringBy.Equal(now.AddDate(0, 0, adminapp.ExpiringDocumentDays)) {
		t.Fatalf("reader called with %v %v %d", stub.view, stub.expiringBy, stub.limit)
	}
	var body struct {
		View    string `json:"view"`
		HasMore bool   `json:"has_more"`
		Items   []struct {
			ExpiresOn  *string `json:"expires_on"`
			DriverName string  `json:"driver_name"`
		} `json:"items"`
	}
	if err := json.Unmarshal(writer.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if body.View != "expiring" || !body.HasMore || len(body.Items) != adminapp.DocumentListLimit ||
		body.Items[0].ExpiresOn == nil || *body.Items[0].ExpiresOn != "2027-01-31" {
		t.Fatalf("view=%s more=%v items=%d first=%+v", body.View, body.HasMore, len(body.Items), body.Items[0])
	}
}
