package http

import (
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

func WriteBookingPaused(w http.ResponseWriter, err error, now time.Time) bool {
	paused, ok := errors.AsType[domain.BookingPausedError](err)
	if !ok {
		return false
	}
	retryAfter := paused.RetryAfter(now)
	w.Header().Set("Retry-After", strconv.Itoa(int((retryAfter+time.Second-1)/time.Second)))
	response.WriteProblem(w, response.Problem{
		Status:  http.StatusForbidden,
		Code:    domain.BookingPausedCode,
		Message: paused.Message(now),
	})
	return true
}
