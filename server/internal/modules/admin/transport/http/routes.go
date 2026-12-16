package http

import (
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type Router struct {
	handler    *Handler
	verifier   *security.TokenManager
	authorizer *security.AdminAuthorizer
}

type RouterDependencies struct {
	Services   Services
	Verifier   *security.TokenManager
	Authorizer *security.AdminAuthorizer
}

func NewRouter(dependencies RouterDependencies) *Router {
	return &Router{
		handler:    NewHandler(dependencies.Services),
		verifier:   dependencies.Verifier,
		authorizer: dependencies.Authorizer,
	}
}

func (router *Router) RegisterRoutes(mux chi.Router) {
	admin := mux.With(
		middleware.RequireAuth(router.verifier),
		middleware.RequireAdmin(router.authorizer),
	)
	admin.Get(api.V1Prefix+"/admin/me", router.handler.Me)
	admin.Get(api.V1Prefix+"/admin/stats", router.handler.Stats)
	admin.Get(api.V1Prefix+"/admin/overview", router.handler.Overview)
	admin.Get(api.V1Prefix+"/admin/documents/queue", router.handler.DriverDocuments)
	admin.Get(api.V1Prefix+"/admin/driver-applications", router.handler.DriverApplications)
	admin.Get(api.V1Prefix+"/admin/driver-applications/{id}", router.handler.DriverApplication)
	admin.Get(api.V1Prefix+"/admin/drivers", router.handler.Drivers)
	admin.Get(api.V1Prefix+"/admin/riders", router.handler.Riders)
	admin.Get(api.V1Prefix+"/admin/trips", router.handler.Trips)
	admin.Get(api.V1Prefix+"/admin/trips/{id}", router.handler.Trip)
	admin.Get(api.V1Prefix+"/admin/bid-sessions", router.handler.BidSessions)
	admin.Post(api.V1Prefix+"/admin/trips/{id}/cancellation-review", router.handler.ReviewCancellation)
	admin.Get(api.V1Prefix+"/admin/safety-reports", router.handler.SafetyReports)
	admin.Post(api.V1Prefix+"/admin/safety-reports/{id}/review", router.handler.ReviewSafetyReport)
	admin.Get(api.V1Prefix+"/admin/emergencies", router.handler.EmergencyStops)
	admin.Post(api.V1Prefix+"/admin/emergencies/{id}/resolve", router.handler.ResolveEmergencyStop)
	admin.Get(api.V1Prefix+"/admin/settlements", router.handler.Settlements)
	admin.Get(api.V1Prefix+"/admin/settlements/{id}", router.handler.Settlement)
	admin.Post(api.V1Prefix+"/admin/settlements/{id}/resolve", router.handler.ResolveSettlement)
	admin.Get(api.V1Prefix+"/admin/wallet-ledger", router.handler.WalletLedger)
	admin.Get(api.V1Prefix+"/admin/driver-earnings", router.handler.DriverEarnings)
	admin.Get(api.V1Prefix+"/admin/reviews", router.handler.Reviews)
	admin.Post(api.V1Prefix+"/admin/reviews/{id}/hide", router.handler.HideReviewComment)
	admin.Post(api.V1Prefix+"/admin/reviews/{id}/restore", router.handler.RestoreReviewComment)
	admin.Get(api.V1Prefix+"/admin/reports/{report}", router.handler.Report)
	admin.Get(api.V1Prefix+"/admin/pricing", router.handler.Pricing)
	admin.Put(api.V1Prefix+"/admin/pricing", router.handler.UpdatePricing)
	admin.Post(api.V1Prefix+"/admin/drivers/{id}/suspend", router.handler.suspend(domain.ManagedDriverRole))
	admin.Post(api.V1Prefix+"/admin/drivers/{id}/reactivate", router.handler.reactivate(domain.ManagedDriverRole))
	admin.Post(api.V1Prefix+"/admin/riders/{id}/suspend", router.handler.suspend(domain.ManagedRiderRole))
	admin.Post(api.V1Prefix+"/admin/riders/{id}/reactivate", router.handler.reactivate(domain.ManagedRiderRole))
}
