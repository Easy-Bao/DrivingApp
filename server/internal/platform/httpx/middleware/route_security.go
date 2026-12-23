package middleware

import (
	"context"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

const _uploadRequestTimeout = 2 * time.Minute

type RouteSecurity struct {
	config      SecurityConfig
	limiter     *RateLimiter
	idempotency *Idempotency
}

type RouteSecurityDependencies struct {
	Config      SecurityConfig
	RateLimiter *RateLimiter
	Idempotency *Idempotency
}

func NewRouteSecurity(dependencies RouteSecurityDependencies) *RouteSecurity {
	return &RouteSecurity{
		config:      normalizedSecurityConfig(dependencies.Config),
		limiter:     dependencies.RateLimiter,
		idempotency: dependencies.Idempotency,
	}
}

func (security *RouteSecurity) Middleware(policy RoutePolicy) func(http.Handler) http.Handler {
	if security == nil {
		return func(next http.Handler) http.Handler { return next }
	}
	if policy == RouteDefault {
		return func(next http.Handler) http.Handler {
			readHandler := security.middlewareFor(RouteRead, next)
			commandHandler := security.middlewareFor(RouteCommand, next)
			return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
				if isStateChangingMethod(request.Method) {
					commandHandler.ServeHTTP(writer, request)
					return
				}
				readHandler.ServeHTTP(writer, request)
			})
		}
	}
	return func(next http.Handler) http.Handler {
		return security.middlewareFor(policy, next)
	}
}

func (security *RouteSecurity) AllowAuthenticationSubject(
	writer http.ResponseWriter,
	request *http.Request,
	subject string,
) bool {
	if security == nil || security.limiter == nil || security.limiter.store == nil || subject == "" {
		return true
	}
	policy, _ := security.limiter.policy(RouteAuthentication)
	policy.scope = "authentication-subject"
	_, allowed := security.limiter.take(writer, request, policy, authenticationSubjectKey(subject))
	return allowed
}

func (security *RouteSecurity) middlewareFor(policy RoutePolicy, next http.Handler) http.Handler {
	handler := next
	if policy == RouteCommand && security.idempotency != nil {
		handler = security.idempotency.Middleware(handler)
	}
	if security.limiter != nil {
		handler = security.limiter.MiddlewareFor(policy)(handler)
	}
	return bodyLimitMiddleware(policy, security.config.JSONBodyLimit, security.config.UploadBodyLimit)(handler)
}

func (security *RouteSecurity) Authenticated(
	policy RoutePolicy,
	authenticate func(http.Handler) http.Handler,
	guards ...func(http.Handler) http.Handler,
) []func(http.Handler) http.Handler {
	chain := make([]func(http.Handler) http.Handler, 0, len(guards)+4)
	chain = append(chain, security.preAuthMiddleware(policy))
	if authenticate != nil {
		chain = append(chain, authenticate)
	}
	chain = append(chain, guards...)
	if security != nil && security.limiter != nil {
		chain = append(chain, security.limiter.AccountLimitFor(policy))
	}
	if policy == RouteDocumentUpload {
		chain = append(chain, ExtendUploadDeadline)
	}
	if policy == RouteCommand && security != nil && security.idempotency != nil {
		chain = append(chain, security.idempotency.Middleware)
	}
	return chain
}

// HonorIdempotencyKey is for creates outside RouteCommand and must run after authentication.
func (security *RouteSecurity) HonorIdempotencyKey(retention time.Duration) func(http.Handler) http.Handler {
	if security == nil || security.idempotency == nil {
		return func(next http.Handler) http.Handler { return next }
	}
	idempotency := *security.idempotency
	WithIdempotencyExpiration(retention)(&idempotency)
	return idempotency.Middleware
}

func (security *RouteSecurity) AuthenticatedRouter(
	mux chi.Router,
	authenticate func(http.Handler) http.Handler,
) func(policy RoutePolicy, guards ...func(http.Handler) http.Handler) chi.Router {
	return func(policy RoutePolicy, guards ...func(http.Handler) http.Handler) chi.Router {
		return mux.With(security.Authenticated(policy, authenticate, guards...)...)
	}
}

func (security *RouteSecurity) preAuthMiddleware(policy RoutePolicy) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		handler := next
		if security != nil && security.limiter != nil {
			handler = security.limiter.AddressCeilingFor(policy)(handler)
		}
		jsonLimit := _defaultJSONBodyLimit
		uploadLimit := _defaultUploadBodyLimit
		if security != nil {
			jsonLimit = security.config.JSONBodyLimit
			uploadLimit = security.config.UploadBodyLimit
		}
		return bodyLimitMiddleware(policy, jsonLimit, uploadLimit)(handler)
	}
}

func bodyLimitMiddleware(policy RoutePolicy, jsonLimit, uploadLimit int64) func(http.Handler) http.Handler {
	if policy == RouteDocumentUpload {
		return DocumentUploadBodyLimit(jsonLimit, uploadLimit)
	}
	return JSONBodyLimit(jsonLimit)
}

// ExtendUploadDeadline must run after authentication so unauthenticated clients keep short server deadlines.
func ExtendUploadDeadline(next http.Handler) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		deadline := time.Now().Add(_uploadRequestTimeout)
		controller := http.NewResponseController(writer)
		_ = controller.SetReadDeadline(deadline)
		_ = controller.SetWriteDeadline(deadline)
		next.ServeHTTP(writer, request)
	})
}

type guestRequestKey struct{}

func IsGuestRequest(request *http.Request) bool {
	guest, _ := request.Context().Value(guestRequestKey{}).(bool)
	return guest
}

func (routeSecurity *RouteSecurity) GuestBudget(
	tokenManager *security.TokenManager,
) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			if _, signedIn := Identity(request); signedIn {
				next.ServeHTTP(writer, request)
				return
			}
			if request.Header.Get("Authorization") != "" && tokenManager != nil {
				if _, signedIn := IdentityFromRequest(request, tokenManager); signedIn {
					next.ServeHTTP(writer, request)
					return
				}
			}
			if routeSecurity != nil && routeSecurity.limiter != nil && routeSecurity.limiter.store != nil {
				limiter := routeSecurity.limiter
				policy := rateLimitPolicy{scope: "guest", limit: limiter.config.Guest, failClosed: true}
				if _, allowed := limiter.take(writer, request, policy, RateLimitClientKey(ClientIPFromRequest(request))); !allowed {
					return
				}
			}
			ctx := context.WithValue(request.Context(), guestRequestKey{}, true)
			next.ServeHTTP(writer, request.WithContext(ctx))
		})
	}
}
