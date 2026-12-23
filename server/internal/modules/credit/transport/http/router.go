package http

import (
	"log/slog"
	"net/http"
	"time"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type Dependencies struct {
	Service       *creditapp.Service
	TopUps        *creditapp.TopUpService
	Verifier      *security.TokenManager
	Authorizer    *security.AdminAuthorizer
	RouteSecurity *middleware.RouteSecurity
	Audit         middleware.AuditRecorder
	Logger        *slog.Logger
}

const _topUpKeyRetention = 24 * time.Hour

type Router struct {
	handler       *Handler
	topUps        *TopUpHandler
	verifier      *security.TokenManager
	authorizer    *security.AdminAuthorizer
	routeSecurity *middleware.RouteSecurity
	audit         middleware.AuditRecorder
	logger        *slog.Logger
}

func NewRouter(dependencies Dependencies) *Router {
	return &Router{
		handler:       NewHandler(dependencies.Service),
		topUps:        NewTopUpHandler(dependencies.TopUps),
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
	withPolicy := router.routeSecurity.AuthenticatedRouter(mux, authenticate)

	basePath := api.V1Prefix + "/drivers/me/credits"
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath, router.handler.Summary)
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath+"/entries", router.handler.Entries)
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath+"/payment-details", router.topUps.PaymentDetails)
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath+"/payment-details/qr", router.topUps.PaymentQRCode)
	withPolicy(middleware.RouteRead, driverOnly).Get(basePath+"/top-ups", router.topUps.DriverTopUps)
	withPolicy(middleware.RouteDocumentUpload, driverOnly).
		With(router.routeSecurity.HonorIdempotencyKey(_topUpKeyRetention)).
		Post(basePath+"/top-ups", router.topUps.RequestTopUp)

	if router.authorizer == nil {
		return
	}
	adminOnly := middleware.RequireAdmin(router.authorizer)
	audited := func(action, targetType string, handler http.HandlerFunc) http.Handler {
		return middleware.Audit(router.audit, router.logger, action, targetType)(handler)
	}
	adminPath := api.V1Prefix + "/admin/credits"
	withPolicy(middleware.RouteRead, adminOnly).Get(adminPath+"/drivers/{id}/entries", router.handler.AdminDriverEntries)
	withPolicy(middleware.RouteRead, adminOnly).Get(adminPath+"/payment-details", router.topUps.AdminPaymentDetails)
	withPolicy(middleware.RouteRead, adminOnly).Get(adminPath+"/payment-details/qr", router.topUps.PaymentQRCode)
	withPolicy(middleware.RouteDocumentUpload, adminOnly).Method(
		http.MethodPut,
		adminPath+"/payment-details",
		audited("credit_payment_details.updated", "credit_payment_details", router.topUps.SavePaymentDetails),
	)
	withPolicy(middleware.RouteRead, adminOnly).Get(adminPath+"/top-ups", router.topUps.AdminTopUps)
	withPolicy(middleware.RouteRead, adminOnly).Get(adminPath+"/top-ups/{id}", router.topUps.AdminTopUp)
	withPolicy(middleware.RouteRead, adminOnly).Get(adminPath+"/top-ups/{id}/proof", router.topUps.Proof)
	withPolicy(middleware.RouteCommand, adminOnly).Method(
		http.MethodPost,
		adminPath+"/top-ups/{id}/approve",
		audited("credit_top_up.approved", "credit_top_up", router.topUps.Approve),
	)
	withPolicy(middleware.RouteCommand, adminOnly).Method(
		http.MethodPost,
		adminPath+"/top-ups/{id}/reject",
		audited("credit_top_up.rejected", "credit_top_up", router.topUps.Reject),
	)
}
