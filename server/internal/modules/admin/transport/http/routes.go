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
	authenticate := middleware.RequireAuth(router.verifier)
	adminOnly := middleware.RequireAdmin(router.authorizer)
	withPolicy := router.security.AuthenticatedRouter(mux, authenticate)
	read := withPolicy(middleware.RouteRead, adminOnly)
	command := withPolicy(middleware.RouteCommand, adminOnly)

	read.Get(api.V1Prefix+"/admin/me", router.handler.Me)
	command.Method(http.MethodPatch, api.V1Prefix+"/admin/me",
		router.audited("account.renamed", "user", router.handler.UpdateMe))
	read.Get(api.V1Prefix+"/admin/operators", router.handler.Operators)
	command.Method(http.MethodPost, api.V1Prefix+"/admin/operators/{id}/suspend",
		router.audited("operator.suspended", "user", router.handler.suspend(domain.ManagedAdminRole)))
	command.Method(http.MethodPost, api.V1Prefix+"/admin/operators/{id}/reactivate",
		router.audited("operator.reactivated", "user", router.handler.reactivate(domain.ManagedAdminRole)))
	read.Get(api.V1Prefix+"/admin/audit-events", router.handler.AuditEvents)
	read.Get(api.V1Prefix+"/admin/announcements", router.handler.Announcements)
	// Audited inside the store, in the same transaction that queues the notifications.
	command.Method(http.MethodPost, api.V1Prefix+"/admin/announcements", http.HandlerFunc(router.handler.SendAnnouncement))
	read.Get(api.V1Prefix+"/admin/stats", router.handler.Stats)
	read.Get(api.V1Prefix+"/admin/overview", router.handler.Overview)
	read.Get(api.V1Prefix+"/admin/documents/queue", router.handler.DriverDocuments)
	read.Get(api.V1Prefix+"/admin/driver-applications", router.handler.DriverApplications)
	read.Get(api.V1Prefix+"/admin/driver-applications/{id}", router.handler.DriverApplication)
	read.Get(api.V1Prefix+"/admin/drivers", router.handler.Drivers)
	read.Get(api.V1Prefix+"/admin/riders", router.handler.Riders)
	read.Get(api.V1Prefix+"/admin/trips", router.handler.Trips)
	read.Get(api.V1Prefix+"/admin/trips/{id}", router.handler.Trip)
	read.Get(api.V1Prefix+"/admin/bid-sessions", router.handler.BidSessions)
	command.Method(http.MethodPost, api.V1Prefix+"/admin/trips/{id}/cancellation-review",
		router.audited("trip.cancellation_reviewed", "ride", router.handler.ReviewCancellation))
	read.Get(api.V1Prefix+"/admin/safety-reports", router.handler.SafetyReports)
	read.Get(api.V1Prefix+"/admin/lost-item-reports", router.handler.LostItemReports)
	command.Method(http.MethodPost, api.V1Prefix+"/admin/safety-reports/{id}/review",
		router.audited("safety_report.reviewed", "safety_report", router.handler.ReviewSafetyReport))
	read.Get(api.V1Prefix+"/admin/emergencies", router.handler.EmergencyStops)
	command.Method(http.MethodPost, api.V1Prefix+"/admin/emergencies/{id}/resolve",
		router.audited("emergency.resolved", "emergency", router.handler.ResolveEmergencyStop))
	read.Get(api.V1Prefix+"/admin/settlements", router.handler.Settlements)
	read.Get(api.V1Prefix+"/admin/settlements/{id}", router.handler.Settlement)
	command.Method(http.MethodPost, api.V1Prefix+"/admin/settlements/{id}/resolve",
		router.audited("settlement.resolved", "settlement", router.handler.ResolveSettlement))
	read.Get(api.V1Prefix+"/admin/wallet-ledger", router.handler.WalletLedger)
	read.Get(api.V1Prefix+"/admin/driver-earnings", router.handler.DriverEarnings)
	read.Get(api.V1Prefix+"/admin/reviews", router.handler.Reviews)
	command.Method(http.MethodPost, api.V1Prefix+"/admin/reviews/{id}/hide",
		router.audited("review.comment_hidden", "review", router.handler.HideReviewComment))
	command.Method(http.MethodPost, api.V1Prefix+"/admin/reviews/{id}/restore",
		router.audited("review.comment_restored", "review", router.handler.RestoreReviewComment))
	read.Get(api.V1Prefix+"/admin/reports/{report}", router.handler.Report)
	read.Get(api.V1Prefix+"/admin/pricing", router.handler.Pricing)
	command.Method(http.MethodPut, api.V1Prefix+"/admin/pricing",
		router.audited("pricing.updated", "pricing", router.handler.UpdatePricing))
	command.Method(http.MethodPost, api.V1Prefix+"/admin/drivers/{id}/suspend",
		router.audited("driver.suspended", "user", router.handler.suspend(domain.ManagedDriverRole)))
	command.Method(http.MethodPost, api.V1Prefix+"/admin/drivers/{id}/reactivate",
		router.audited("driver.reactivated", "user", router.handler.reactivate(domain.ManagedDriverRole)))
	command.Method(http.MethodPost, api.V1Prefix+"/admin/riders/{id}/suspend",
		router.audited("rider.suspended", "user", router.handler.suspend(domain.ManagedRiderRole)))
	command.Method(http.MethodPost, api.V1Prefix+"/admin/riders/{id}/reactivate",
		router.audited("rider.reactivated", "user", router.handler.reactivate(domain.ManagedRiderRole)))
}
