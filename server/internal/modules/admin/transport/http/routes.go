package http

import (
	"log/slog"
	"net/http"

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
	audit      middleware.AuditRecorder
	logger     *slog.Logger
	setupToken string
	security   *middleware.RouteSecurity
}

type RouterDependencies struct {
	Services      Services
	Verifier      *security.TokenManager
	Authorizer    *security.AdminAuthorizer
	Audit         middleware.AuditRecorder
	Logger        *slog.Logger
	SetupToken    string
	RouteSecurity *middleware.RouteSecurity
}

func NewRouter(dependencies RouterDependencies) *Router {
	return &Router{
		handler:    NewHandler(dependencies.Services),
		verifier:   dependencies.Verifier,
		authorizer: dependencies.Authorizer,
		audit:      dependencies.Audit,
		logger:     dependencies.Logger,
		setupToken: dependencies.SetupToken,
		security:   dependencies.RouteSecurity,
	}
}

func (router *Router) audited(action, targetType string, handler http.HandlerFunc) http.Handler {
	return middleware.Audit(router.audit, router.logger, action, targetType)(handler)
}

func (router *Router) registerSetupRoutes(mux chi.Router) {
	if len(router.setupToken) < domain.MinAdminSetupTokenLength {
		return
	}
	guards := []func(http.Handler) http.Handler{}
	if router.security != nil {
		guards = append(guards, router.security.Middleware(middleware.RouteAuthentication))
	}
	guards = append(guards, requireSetupToken(router.setupToken))
	setup := mux.With(guards...)
	setup.Get(api.V1Prefix+"/admin/setup", router.handler.SetupStatus)
	setup.Post(api.V1Prefix+"/admin/setup", router.handler.SetupAdmin)
	if router.logger != nil {
		router.logger.Warn("admin setup is open; remove ADMIN_SETUP_TOKEN and restart once the first admin exists")
	}
}

func (router *Router) RegisterRoutes(mux chi.Router) {
	router.registerSetupRoutes(mux)
	admin := mux.With(
		middleware.RequireAuth(router.verifier),
		middleware.RequireAdmin(router.authorizer),
	)
	admin.Get(api.V1Prefix+"/admin/me", router.handler.Me)
	admin.Method(http.MethodPatch, api.V1Prefix+"/admin/me",
		router.audited("account.renamed", "user", router.handler.UpdateMe))
	admin.Get(api.V1Prefix+"/admin/operators", router.handler.Operators)
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/operators/{id}/suspend",
		router.audited("operator.suspended", "user", router.handler.suspend(domain.ManagedAdminRole)))
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/operators/{id}/reactivate",
		router.audited("operator.reactivated", "user", router.handler.reactivate(domain.ManagedAdminRole)))
	admin.Get(api.V1Prefix+"/admin/audit-events", router.handler.AuditEvents)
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
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/trips/{id}/cancellation-review",
		router.audited("trip.cancellation_reviewed", "ride", router.handler.ReviewCancellation))
	admin.Get(api.V1Prefix+"/admin/safety-reports", router.handler.SafetyReports)
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/safety-reports/{id}/review",
		router.audited("safety_report.reviewed", "safety_report", router.handler.ReviewSafetyReport))
	admin.Get(api.V1Prefix+"/admin/emergencies", router.handler.EmergencyStops)
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/emergencies/{id}/resolve",
		router.audited("emergency.resolved", "emergency", router.handler.ResolveEmergencyStop))
	admin.Get(api.V1Prefix+"/admin/settlements", router.handler.Settlements)
	admin.Get(api.V1Prefix+"/admin/settlements/{id}", router.handler.Settlement)
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/settlements/{id}/resolve",
		router.audited("settlement.resolved", "settlement", router.handler.ResolveSettlement))
	admin.Get(api.V1Prefix+"/admin/wallet-ledger", router.handler.WalletLedger)
	admin.Get(api.V1Prefix+"/admin/driver-earnings", router.handler.DriverEarnings)
	admin.Get(api.V1Prefix+"/admin/reviews", router.handler.Reviews)
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/reviews/{id}/hide",
		router.audited("review.comment_hidden", "review", router.handler.HideReviewComment))
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/reviews/{id}/restore",
		router.audited("review.comment_restored", "review", router.handler.RestoreReviewComment))
	admin.Get(api.V1Prefix+"/admin/reports/{report}", router.handler.Report)
	admin.Get(api.V1Prefix+"/admin/pricing", router.handler.Pricing)
	admin.Method(http.MethodPut, api.V1Prefix+"/admin/pricing",
		router.audited("pricing.updated", "pricing", router.handler.UpdatePricing))
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/drivers/{id}/suspend",
		router.audited("driver.suspended", "user", router.handler.suspend(domain.ManagedDriverRole)))
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/drivers/{id}/reactivate",
		router.audited("driver.reactivated", "user", router.handler.reactivate(domain.ManagedDriverRole)))
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/riders/{id}/suspend",
		router.audited("rider.suspended", "user", router.handler.suspend(domain.ManagedRiderRole)))
	admin.Method(http.MethodPost, api.V1Prefix+"/admin/riders/{id}/reactivate",
		router.audited("rider.reactivated", "user", router.handler.reactivate(domain.ManagedRiderRole)))
}
