package http

import (
	"log/slog"
	"net/http"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type Router struct {
	handler       *Handler
	verifier      *security.TokenManager
	authorizer    *security.AdminAuthorizer
	routeSecurity *middleware.RouteSecurity
	audit         middleware.AuditRecorder
	logger        *slog.Logger
}

type RouterDependencies struct {
	Service       *app.DocumentService
	Verifier      *security.TokenManager
	Authorizer    *security.AdminAuthorizer
	RouteSecurity *middleware.RouteSecurity
	Audit         middleware.AuditRecorder
	Logger        *slog.Logger
}

func NewRouter(dependencies RouterDependencies) *Router {
	return &Router{
		handler:       NewHandler(dependencies.Service),
		verifier:      dependencies.Verifier,
		authorizer:    dependencies.Authorizer,
		routeSecurity: dependencies.RouteSecurity,
		audit:         dependencies.Audit,
		logger:        dependencies.Logger,
	}
}

func (router *Router) RegisterRoutes(mux chi.Router) {
	authenticate := middleware.RequireAuth(router.verifier)
	driverOnly := middleware.RequireRole(security.RoleDriver)
	passengerOnly := middleware.RequireRole(security.RolePassenger)
	adminOnly := middleware.RequireAdmin(router.authorizer)
	withPolicy := router.routeSecurity.AuthenticatedRouter(mux, authenticate)

	legacyPath := api.V1Prefix + "/driver/documents"
	canonicalPath := api.V1Prefix + "/drivers/me/documents"
	withPolicy(middleware.RouteDocumentUpload, driverOnly).Post(canonicalPath, router.handler.Upload)
	withPolicy(middleware.RouteDocumentUpload, driverOnly).Post(canonicalPath+"/{type}", router.handler.UploadMultipart)
	withPolicy(middleware.RouteRead, driverOnly).Get(canonicalPath+"/status", router.handler.Status)
	withPolicy(middleware.RouteRead, driverOnly).Get(canonicalPath+"/{id}/content", router.handler.DriverContent)
	withPolicy(
		middleware.RouteDocumentUpload,
		driverOnly,
		middleware.Deprecation(canonicalPath),
	).Post(legacyPath, router.handler.Upload)
	withPolicy(
		middleware.RouteRead,
		driverOnly,
		middleware.Deprecation(canonicalPath+"/status"),
	).Get(legacyPath+"/status", router.handler.Status)
	withPolicy(
		middleware.RouteRead,
		driverOnly,
		middleware.DeprecationPrefix(legacyPath+"/", canonicalPath+"/"),
	).Get(legacyPath+"/{id}/content", router.handler.DriverContent)
	audited := func(action, targetType string, handler http.HandlerFunc) http.Handler {
		return middleware.Audit(router.audit, router.logger, action, targetType)(handler)
	}
	withPolicy(middleware.RouteRead, passengerOnly).Get(api.V1Prefix+"/drivers/{id}/photo", router.handler.DriverPhoto)
	withPolicy(middleware.RouteRead, adminOnly).Get(api.V1Prefix+"/admin/documents", router.handler.ReviewQueue)
	withPolicy(middleware.RouteRead, adminOnly).Method(
		http.MethodGet,
		api.V1Prefix+"/admin/documents/{id}/content",
		audited("document.viewed", "document", router.handler.AdminContent),
	)
	withPolicy(middleware.RouteCommand, adminOnly).Method(
		http.MethodPatch,
		api.V1Prefix+"/admin/documents/{id}/review",
		audited("document.reviewed", "document", router.handler.Review),
	)
	withPolicy(middleware.RouteCommand, adminOnly).Method(
		http.MethodPost,
		api.V1Prefix+"/admin/documents/{id}/reopen",
		audited("document.reopened", "document", router.handler.Reopen),
	)
	withPolicy(middleware.RouteCommand, adminOnly).Method(
		http.MethodPost,
		api.V1Prefix+"/admin/documents/{id}/expiry-reminder",
		audited("document.expiry_reminded", "document", router.handler.RemindExpiry),
	)
	withPolicy(middleware.RouteCommand, adminOnly).Method(
		http.MethodPost,
		api.V1Prefix+"/admin/documents/expiry-reminders",
		audited("document.expiry_reminders_sent", "document", router.handler.RemindDueExpiries),
	)
}
