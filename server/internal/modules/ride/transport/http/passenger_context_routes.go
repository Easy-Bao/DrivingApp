package http

import (
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type PassengerContextRouter struct {
	verifier      *security.TokenManager
	handler       *PassengerContextHandler
	routeSecurity *middleware.RouteSecurity
}

func NewPassengerContextRouter(dependencies PassengerContextDependencies) *PassengerContextRouter {
	return &PassengerContextRouter{
		handler:       NewPassengerContextHandler(dependencies),
		verifier:      dependencies.Verifier,
		routeSecurity: dependencies.RouteSecurity,
	}
}

func (router *PassengerContextRouter) RegisterRoutes(mux chi.Router) {
	canonicalPath := api.V1Prefix + "/passengers/me/home"
	read := router.routeSecurity.Middleware(middleware.RouteRead)
	// Guests get an address lookup from a paid provider, within a small budget.
	guestBudget := router.routeSecurity.GuestBudget(router.verifier)
	mux.With(read, guestBudget).Get(canonicalPath, router.handler.GetRideContext)
	mux.With(read, guestBudget, middleware.Deprecation(canonicalPath)).Get(
		api.V1Prefix+"/passenger/home",
		router.handler.GetRideContext,
	)
}
