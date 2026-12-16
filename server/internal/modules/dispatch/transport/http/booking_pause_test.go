package http

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func TestDispatchErrorExplainsBookingPause(t *testing.T) {
	recorder := httptest.NewRecorder()
	err := fmt.Errorf("create bid session: %w", ridedomain.BookingPausedError{Until: time.Now().Add(25 * time.Minute)})

	writeDispatchError(recorder, err)

	if recorder.Code != http.StatusForbidden {
		t.Fatalf("status = %d, want 403", recorder.Code)
	}
	if retry := recorder.Header().Get("Retry-After"); retry != "1500" && retry != "1499" {
		t.Fatalf("Retry-After = %q", retry)
	}
	var problem struct {
		Code    string `json:"code"`
		Message string `json:"message"`
	}
	if decodeErr := json.Unmarshal(recorder.Body.Bytes(), &problem); decodeErr != nil {
		t.Fatal(decodeErr)
	}
	if problem.Code != ridedomain.BookingPausedCode ||
		problem.Message != "Booking is paused after several cancellations. Try again in 25 minutes." {
		t.Fatalf("problem = %+v", problem)
	}
}
