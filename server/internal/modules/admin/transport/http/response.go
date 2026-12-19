package http

import (
	"net/http"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const (
	maxSmallPayloadBytes  = 4 << 10
	maxReviewPayloadBytes = 8 << 10
)

type statsResponse struct {
	Users           int `json:"users"`
	Rides           int `json:"rides"`
	DriverDocuments int `json:"driver_documents"`
}

func statsResponseFromDomain(stats domain.Stats) statsResponse {
	return statsResponse{
		Users:           stats.Users,
		Rides:           stats.Rides,
		DriverDocuments: stats.DriverDocuments,
	}
}

func (handler *Handler) adminPrincipal(w http.ResponseWriter, r *http.Request) (int, bool) {
	principal, ok := middleware.PrincipalFromRequest(r)
	if !ok {
		response.Error(w, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return 0, false
	}
	return principal.UserID, true
}
