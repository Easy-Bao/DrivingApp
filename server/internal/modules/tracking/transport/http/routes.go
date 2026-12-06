package http

import (
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type TrackingRouter struct {
	handler       *TrackingHandler
	auth          *security.TokenManager
	routeSecurity *middleware.RouteSecurity
}

func NewTrackingRouter(dependencies TrackingDependencies) *TrackingRouter {
	return &TrackingRouter{
		handler:       NewTrackingHandler(dependencies),
		auth:          dependencies.Auth,
		routeSecurity: dependencies.RouteSecurity,
	}
}

func (router *TrackingRouter) RegisterRoutes(mux chi.Router) {
	driverOnly := middleware.RequireRole(security.RoleDriver)
	passengerOnly := middleware.RequireRole(security.RolePassenger)
	mux.With(
		router.routeSecurity.Authenticated(middleware.RouteTelemetry, middleware.RequireAuth(router.auth))...,
	).Group(func(protected chi.Router) {
		protected.With(driverOnly).Get(api.V1Prefix+"/telemetry/location/{driverID}", router.handler.GetDriverLocation)
		protected.With(passengerOnly).Get(
			api.V1Prefix+"/telemetry/rides/{rideID}/driver",
			router.handler.GetRideDriverLocation,
		)
		protected.With(driverOnly).Post(api.V1Prefix+"/telemetry/location", router.handler.UpdateDriverLocation)
		protected.With(driverOnly).Delete(api.V1Prefix+"/telemetry/location", router.handler.DeleteDriverLocation)
		protected.With(passengerOnly).Post(
			api.V1Prefix+"/telemetry/passenger/{rideID}",
			router.handler.UpdatePassengerLocation,
		)
		protected.With(driverOnly).Get(api.V1Prefix+"/telemetry/passenger/{rideID}", router.handler.GetPassengerLocation)
	})
	// Nearby positions are a lookup, not a live stream; the telemetry
	// allowance would let one account map every online driver every second.
	mux.With(
		router.routeSecurity.Authenticated(middleware.RouteRead, middleware.RequireAuth(router.auth), passengerOnly)...,
	).Get(api.V1Prefix+"/telemetry/location/nearby", router.handler.NearbyDrivers)
}
