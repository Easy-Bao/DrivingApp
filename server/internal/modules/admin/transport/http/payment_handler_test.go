package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

type paymentStoreStub struct {
	query domain.ListQuery
}

func (stub *paymentStoreStub) DriverEarnings(_ context.Context, query domain.ListQuery, _ int) ([]domain.DriverEarnings, error) {
	stub.query = query
	return []domain.DriverEarnings{{DriverID: 3, CompletedTrips: 25, FaresAmount: 66100}}, nil
}

func TestDriverEarningsShowsTripsAndFullFares(t *testing.T) {
	stub := &paymentStoreStub{}
	handler := NewHandler(Services{Payments: adminapp.NewPaymentService(stub)})
	send := func(handler *Handler, target string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		handler.DriverEarnings(recorder, httptest.NewRequest(http.MethodGet, target, nil))
		return recorder
	}

	list := send(handler, "/driver-earnings?q=Xyrel")
	if list.Code != http.StatusOK || stub.query.Search != "Xyrel" {
		t.Fatalf("status = %d, query = %+v", list.Code, stub.query)
	}
	for _, want := range []string{`"completed_trips":25`, `"fares_amount":66100`, `"next_cursor":""`} {
		if !strings.Contains(list.Body.String(), want) {
			t.Fatalf("body = %s, want %s", list.Body.String(), want)
		}
	}
	if code := send(handler, "/driver-earnings?cursor=bad").Code; code != http.StatusBadRequest {
		t.Fatalf("bad cursor status = %d", code)
	}
	if code := send(NewHandler(Services{}), "/driver-earnings").Code; code != http.StatusInternalServerError {
		t.Fatalf("missing service status = %d", code)
	}
}
