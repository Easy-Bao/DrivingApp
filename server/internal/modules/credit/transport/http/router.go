package http

import (
	"net/http"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type Dependencies struct {
	Service       *creditapp.Service
	Verifier      *security.TokenManager
	RouteSecurity *middleware.RouteSecurity
}

type Router struct {
	handler       *Handler
	verifier      *security.TokenManager
	routeSecurity *middleware.RouteSecurity
}

func NewRouter(dependencies Dependencies) *Router {
	return &Router{
		handler:       NewHandler(dependencies.Service),
		verifier:      dependencies.Verifier,
		routeSecurity: dependencies.RouteSecurity,
	}
}

func (router *Router) RegisterRoutes(mux chi.Router) {
	authenticate := middleware.RequireAuth(router.verifier)
	driverOnly := middleware.RequireRole(security.RoleDriver)
	withPolicy := func(
		policy middleware.RoutePolicy,
		guards ...func(http.Handler) http.Handler,
	) chi.Router {
		return mux.With(router.routeSecurity.Authenticated(policy, authenticate, guards...)...)
	}

	basePath := api.V1Prefix + "/drivers/me/credits"
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath, router.handler.Summary)
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath+"/entries", router.handler.Entries)
}
