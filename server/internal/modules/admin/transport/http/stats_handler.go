package http

import (
	"net/http"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type Services struct {
	Stats    *adminapp.StatsService
	Accounts *adminapp.AccountService
}

type Handler struct {
	service  *adminapp.StatsService
	accounts *adminapp.AccountService
}

func NewHandler(services Services) *Handler {
	return &Handler{service: services.Stats, accounts: services.Accounts}
}

func (handler *Handler) Stats(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.service == nil {
		response.Error(w, http.StatusInternalServerError, "Dashboard statistics are temporarily unavailable.")
		return
	}
	stats, err := handler.service.Stats(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Dashboard statistics are temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, statsResponseFromDomain(stats))
}
