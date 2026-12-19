package http

import (
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type Router struct {
	handler       *Handler
	verifier      *security.TokenManager
	routeSecurity *middleware.RouteSecurity
}

func NewRouter(dependencies Dependencies) *Router {
	return &Router{
		handler:       NewHandler(dependencies),
		verifier:      dependencies.Verifier,
		routeSecurity: dependencies.RouteSecurity,
	}
}

func (router *Router) RegisterRoutes(mux chi.Router) {
	authenticate := middleware.RequireAuth(router.verifier)
	withPolicy := router.routeSecurity.AuthenticatedRouter(mux, authenticate)
	withPolicy(middleware.RouteCommand).Put(api.V1Prefix+"/users/me/push-device", router.handler.RegisterDevice)
	withPolicy(middleware.RouteCommand).Delete(api.V1Prefix+"/users/me/push-device", router.handler.RemoveDevice)
}
