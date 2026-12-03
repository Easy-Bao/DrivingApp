package middleware

import (
	"context"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

// _uploadRequestTimeout bounds one upload. The server-wide read and write
// timeouts suit JSON requests but cut off a photo or document sent over a slow
// mobile uplink.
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

// Authenticated returns a middleware chain that enforces pre-authentication limits
// (request body size and rate limits), authenticates the principal, checks role/access
// guards, and then applies command protections (such as idempotency) scoped to the
// authorized principal.
func (security *RouteSecurity) Authenticated(
	policy RoutePolicy,
	authenticate func(http.Handler) http.Handler,
	guards ...func(http.Handler) http.Handler,
) []func(http.Handler) http.Handler {
	chain := make([]func(http.Handler) http.Handler, 0, len(guards)+3)
	chain = append(chain, security.preAuthMiddleware(policy))
	if authenticate != nil {
		chain = append(chain, authenticate)
	}
	chain = append(chain, guards...)
	if policy == RouteDocumentUpload {
		chain = append(chain, ExtendUploadDeadline)
	}
	if policy == RouteCommand && security != nil && security.idempotency != nil {
		chain = append(chain, security.idempotency.Middleware)
	}
	return chain
}

func (security *RouteSecurity) preAuthMiddleware(policy RoutePolicy) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		handler := next
		if security != nil && security.limiter != nil {
			handler = security.limiter.MiddlewareFor(policy)(handler)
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

// ExtendUploadDeadline gives an authorized upload enough time to send its body
// and store it. It belongs after authentication so unauthenticated clients keep
// the short server-wide deadlines.
func ExtendUploadDeadline(next http.Handler) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		deadline := time.Now().Add(_uploadRequestTimeout)
		controller := http.NewResponseController(writer)
		// Writers without connection deadlines, such as test recorders, keep
		// their defaults.
		_ = controller.SetReadDeadline(deadline)
		_ = controller.SetWriteDeadline(deadline)
		next.ServeHTTP(writer, request)
	})
}

type guestRequestKey struct{}

// IsGuestRequest reports whether GuestBudget admitted request as a caller who
// is not signed in.
func IsGuestRequest(request *http.Request) bool {
	guest, _ := request.Context().Value(guestRequestKey{}).(bool)
	return guest
}

// GuestBudget lets signed-in callers through and limits everyone else to a
// small quota per client, for routes that call paid map providers. A request
// it admits as a guest is marked so handlers can choose a cheaper answer.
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
