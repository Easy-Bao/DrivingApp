package http

import (
	"compress/gzip"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
)

func TestRideHistoryPageUsesLastVisibleRowForCursor(t *testing.T) {
	timestamp := "2026-10-23T10:00:00.123456Z"
	items := make([]domain.Ride, 0, 11)
	for id := 20; id >= 10; id-- {
		items = append(items, domain.Ride{
			ID: id, CreatedAt: &timestamp, PickupName: "Central Station", DropoffName: "Airport Terminal",
		})
	}
	writer := httptest.NewRecorder()
	request := httptest.NewRequest(http.MethodGet, "/", nil)
	request.Header.Set("Accept-Encoding", "gzip")
	writeRideHistoryPage(writer, request, items, sharedrequest.CursorPagination{Limit: 10, Enabled: true}, "driver:9")
	if writer.Header().Get("Content-Encoding") != "gzip" {
		t.Fatal("expected a compressed history page")
	}
	body, err := gzip.NewReader(writer.Body)
	if err != nil {
		t.Fatal(err)
	}
	defer body.Close()
	var page struct {
		Items      []RideResponse `json:"items"`
		HasMore    bool           `json:"has_more"`
		NextCursor string         `json:"next_cursor"`
		NextOffset *int           `json:"next_offset"`
	}
	if err := json.NewDecoder(body).Decode(&page); err != nil {
		t.Fatal(err)
	}
	expected, err := sharedrequest.EncodeListCursor("driver:9", timestamp, 11)
	if err != nil || len(page.Items) != 10 || !page.HasMore || page.NextOffset != nil || page.NextCursor != expected {
		t.Fatalf("page=%+v %v", page, err)
	}
}
