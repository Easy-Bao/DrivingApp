package request

import (
	"math"
	"net/http"
	"strconv"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/go-chi/chi/v5"
)

func ParsePositiveInt32Param(r *http.Request, name string) (int, bool) {
	if r == nil {
		return 0, false
	}
	id, err := strconv.Atoi(chi.URLParam(r, name))
	if err != nil || id <= 0 || int64(id) > math.MaxInt32 {
		return 0, false
	}
	return id, true
}

func PositiveIntParam(w http.ResponseWriter, r *http.Request, name, errMessage string) (int, bool) {
	id, ok := ParsePositiveInt32Param(r, name)
	if !ok {
		response.Error(w, http.StatusBadRequest, errMessage)
		return 0, false
	}
	return id, true
}

func ParsePositiveInt64Param(r *http.Request, name string) (int64, bool) {
	if r == nil {
		return 0, false
	}
	id, err := strconv.ParseInt(chi.URLParam(r, name), 10, 64)
	if err != nil || id <= 0 {
		return 0, false
	}
	return id, true
}

func PositiveInt64Param(w http.ResponseWriter, r *http.Request, name, errMessage string) (int64, bool) {
	id, ok := ParsePositiveInt64Param(r, name)
	if !ok {
		response.Error(w, http.StatusBadRequest, errMessage)
		return 0, false
	}
	return id, true
}
