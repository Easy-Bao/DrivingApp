package http

import (
	"errors"
	"net/http"
	"strconv"
	"time"

	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

func writeBookingPaused(w http.ResponseWriter, err error, now time.Time) bool {
	var paused ridedomain.BookingPausedError
	if !errors.As(err, &paused) {
		return false
	}
	retryAfter := paused.RetryAfter(now)
	w.Header().Set("Retry-After", strconv.Itoa(int((retryAfter+time.Second-1)/time.Second)))
	response.WriteProblem(w, response.Problem{
		Status:  http.StatusForbidden,
		Code:    ridedomain.BookingPausedCode,
		Message: paused.Message(now),
	})
	return true
}
