package http

import (
	"errors"
	"net/http"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

const _maxDeviceRequestBytes = 8 << 10

type Dependencies struct {
	Devices       *application.DeviceService
	Verifier      *security.TokenManager
	RouteSecurity *middleware.RouteSecurity
}

type Handler struct {
	devices  *application.DeviceService
	verifier *security.TokenManager
}

func NewHandler(dependencies Dependencies) *Handler {
	return &Handler{devices: dependencies.Devices, verifier: dependencies.Verifier}
}

type registerDeviceRequest struct {
	Token    string `json:"token"`
	Platform string `json:"platform"`
}

type removeDeviceRequest struct {
	Token string `json:"token"`
}

func (handler *Handler) RegisterDevice(writer http.ResponseWriter, request *http.Request) {
	userID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	var input registerDeviceRequest
	if sharedrequest.DecodeJSONV2(writer, request, &input, _maxDeviceRequestBytes) != nil {
		response.Error(writer, http.StatusBadRequest, "invalid push device")
		return
	}
	if err := handler.devices.Register(request.Context(), userID, input.Token, input.Platform); err != nil {
		handler.writeError(writer, err)
		return
	}
	writer.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) RemoveDevice(writer http.ResponseWriter, request *http.Request) {
	userID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	var input removeDeviceRequest
	if sharedrequest.DecodeJSONV2(writer, request, &input, _maxDeviceRequestBytes) != nil {
		response.Error(writer, http.StatusBadRequest, "invalid push device")
		return
	}
	if err := handler.devices.Unregister(request.Context(), userID, input.Token); err != nil {
		handler.writeError(writer, err)
		return
	}
	writer.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) writeError(writer http.ResponseWriter, err error) {
	if errors.Is(err, domain.ErrInvalidDevice) {
		response.Error(writer, http.StatusBadRequest, "invalid push device")
		return
	}
	response.Error(writer, http.StatusServiceUnavailable, "Notifications are temporarily unavailable.")
}
