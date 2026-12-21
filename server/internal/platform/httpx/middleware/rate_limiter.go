package middleware

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"log/slog"
	"net/http"
	"strconv"
	"time"
)

type RateLimiter struct {
	store  CounterStore
	config RateLimitConfig
}

type RateLimiterDependencies struct {
	Store  CounterStore
	Config RateLimitConfig
}

type RateLimitConfig struct {
	Authentication int64
	Refresh        int64
	Location       int64
	Fare           int64
	Connection     int64
	Telemetry      int64
	Mutation       int64
	Upload         int64
	Read           int64
	Guest          int64
	Window         time.Duration
}

func DefaultRateLimitConfig() RateLimitConfig {
	return RateLimitConfig{
		Authentication: 10,
		Refresh:        10,
		Location:       60,
		Fare:           30,
		Connection:     30,
		Telemetry:      600,
		Mutation:       120,
		Upload:         20,
		Read:           300,
		Guest:          10,
		Window:         time.Minute,
	}
}

func NewRateLimiter(dependencies RateLimiterDependencies) *RateLimiter {
	return &RateLimiter{
		store:  dependencies.Store,
		config: normalizedRateLimitConfig(dependencies.Config),
	}
}

func (limiter *RateLimiter) Middleware(next http.Handler) http.Handler {
	return limiter.MiddlewareFor(RouteDefault)(next)
}

func (limiter *RateLimiter) MiddlewareFor(routePolicy RoutePolicy) func(http.Handler) http.Handler {
	if routePolicy == RouteDefault {
		return func(next http.Handler) http.Handler {
			readHandler := limiter.policyMiddleware(RouteRead, next)
			commandHandler := limiter.policyMiddleware(RouteCommand, next)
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
		return limiter.policyMiddleware(routePolicy, next)
	}
}

// Carrier-grade NAT and shared Wi-Fi put many riders behind one address, so
// signed-in routes apply only this coarse per-address ceiling before
// authentication and enforce the real limit per account afterwards.
const _addressCeilingMultiplier = 10

// AddressCeilingFor bounds unauthenticated floods on a signed-in route.
func (limiter *RateLimiter) AddressCeilingFor(routePolicy RoutePolicy) func(http.Handler) http.Handler {
	return limiter.keyedMiddlewareFor(routePolicy, "address-", _addressCeilingMultiplier, func(request *http.Request) string {
		return RateLimitClientKey(ClientIPFromRequest(request))
	})
}

// AccountLimitFor must run after authentication; it falls back to the client
// address when the request carries no principal.
func (limiter *RateLimiter) AccountLimitFor(routePolicy RoutePolicy) func(http.Handler) http.Handler {
	return limiter.keyedMiddlewareFor(routePolicy, "", 1, func(request *http.Request) string {
		if principal, ok := PrincipalFromRequest(request); ok {
			return "account:" + strconv.Itoa(principal.UserID)
		}
		return RateLimitClientKey(ClientIPFromRequest(request))
	})
}

func (limiter *RateLimiter) keyedMiddlewareFor(
	routePolicy RoutePolicy,
	scopePrefix string,
	multiplier int64,
	subject func(*http.Request) string,
) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		if routePolicy == RouteDefault {
			read := limiter.keyedPolicyMiddleware(RouteRead, scopePrefix, multiplier, subject, next)
			command := limiter.keyedPolicyMiddleware(RouteCommand, scopePrefix, multiplier, subject, next)
			return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
				if isStateChangingMethod(request.Method) {
					command.ServeHTTP(writer, request)
					return
				}
				read.ServeHTTP(writer, request)
			})
		}
		return limiter.keyedPolicyMiddleware(routePolicy, scopePrefix, multiplier, subject, next)
	}
}

func (limiter *RateLimiter) policyMiddleware(routePolicy RoutePolicy, next http.Handler) http.Handler {
	return limiter.keyedPolicyMiddleware(routePolicy, "", 1, func(request *http.Request) string {
		return RateLimitClientKey(ClientIPFromRequest(request))
	}, next)
}

func (limiter *RateLimiter) keyedPolicyMiddleware(
	routePolicy RoutePolicy,
	scopePrefix string,
	multiplier int64,
	subject func(*http.Request) string,
	next http.Handler,
) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		if limiter == nil || limiter.store == nil {
			next.ServeHTTP(writer, request)
			return
		}

		if request.Method == http.MethodOptions {
			next.ServeHTTP(writer, request)
			return
		}
		policy, enabled := limiter.policy(routePolicy)
		if !enabled {
			next.ServeHTTP(writer, request)
			return
		}
		policy.scope = scopePrefix + policy.scope
		policy.limit *= multiplier
		remaining, allowed := limiter.take(writer, request, policy, subject(request))
		if !allowed {
			return
		}
		if remaining >= 0 {
			writeRateLimitHeaders(writer, policy.limit, remaining)
		}
		next.ServeHTTP(writer, request)
	})
}

func (limiter *RateLimiter) take(
	writer http.ResponseWriter,
	request *http.Request,
	policy rateLimitPolicy,
	subject string,
) (remaining int64, allowed bool) {
	now := time.Now()
	key := fmt.Sprintf("rate:%s:%s:%d", policy.scope, subject, windowKey(now, limiter.config.Window))
	count, err := limiter.store.Increment(request.Context(), key, limiter.config.Window)
	if err != nil {
		if policy.failClosed {
			writeProtectionUnavailable(writer)
			return 0, false
		}
		slog.WarnContext(request.Context(), "rate limiter store failed open", "scope", policy.scope, "error", err)
		return -1, true
	}
	if count > policy.limit {
		writeRateLimitHeaders(writer, policy.limit, 0)
		writer.Header().Set("Retry-After", strconv.FormatInt(retryAfterSeconds(now, limiter.config.Window), 10))
		writeSecurityError(writer, http.StatusTooManyRequests, "too many requests")
		return 0, false
	}
	return policy.limit - count, true
}

func writeRateLimitHeaders(writer http.ResponseWriter, limit, remaining int64) {
	writer.Header().Set("X-RateLimit-Limit", strconv.FormatInt(limit, 10))
	writer.Header().Set("X-RateLimit-Remaining", strconv.FormatInt(remaining, 10))
}

func authenticationSubjectKey(subject string) string {
	digest := sha256.Sum256([]byte(subject))
	return hex.EncodeToString(digest[:])
}

type rateLimitPolicy struct {
	scope      string
	limit      int64
	failClosed bool
}

func (limiter *RateLimiter) policy(routePolicy RoutePolicy) (rateLimitPolicy, bool) {
	switch routePolicy {
	case RouteHealth:
		return rateLimitPolicy{}, false
	case RouteAuthentication:
		return rateLimitPolicy{scope: "authentication", limit: limiter.config.Authentication, failClosed: true}, true
	case RouteRefresh:
		return rateLimitPolicy{scope: "refresh", limit: limiter.config.Refresh, failClosed: true}, true
	case RouteLocationQuery:
		return rateLimitPolicy{scope: "location", limit: limiter.config.Location, failClosed: true}, true
	case RouteFareQuery:
		return rateLimitPolicy{scope: "fare", limit: limiter.config.Fare, failClosed: true}, true
	case RouteRealtimeConnection:
		return rateLimitPolicy{scope: "connection", limit: limiter.config.Connection, failClosed: true}, true
	case RouteTelemetry:
		return rateLimitPolicy{scope: "telemetry", limit: limiter.config.Telemetry}, true
	case RouteDocumentUpload:
		return rateLimitPolicy{scope: "upload", limit: limiter.config.Upload}, true
	case RouteCommand, RouteOnlinePresence:
		return rateLimitPolicy{scope: "mutation", limit: limiter.config.Mutation}, true
	case RouteRead:
		return rateLimitPolicy{scope: "read", limit: limiter.config.Read}, true
	default:
		return rateLimitPolicy{}, false
	}
}

func normalizedRateLimitConfig(config RateLimitConfig) RateLimitConfig {
	defaults := DefaultRateLimitConfig()
	config.Authentication = positiveOrDefault(config.Authentication, defaults.Authentication)
	config.Refresh = positiveOrDefault(config.Refresh, defaults.Refresh)
	config.Location = positiveOrDefault(config.Location, defaults.Location)
	config.Fare = positiveOrDefault(config.Fare, defaults.Fare)
	config.Connection = positiveOrDefault(config.Connection, defaults.Connection)
	config.Telemetry = positiveOrDefault(config.Telemetry, defaults.Telemetry)
	config.Mutation = positiveOrDefault(config.Mutation, defaults.Mutation)
	config.Upload = positiveOrDefault(config.Upload, defaults.Upload)
	config.Read = positiveOrDefault(config.Read, defaults.Read)
	config.Guest = positiveOrDefault(config.Guest, defaults.Guest)
	config.Window = positiveOrDefault(config.Window, defaults.Window)
	return config
}

func positiveOrDefault[T ~int64](value, fallback T) T {
	if value <= 0 {
		return fallback
	}
	return value
}

func windowKey(now time.Time, window time.Duration) int64 {
	windowNanoseconds := window.Nanoseconds()
	if windowNanoseconds <= 0 {
		windowNanoseconds = time.Second.Nanoseconds()
	}
	return now.UnixNano() / windowNanoseconds
}

func retryAfterSeconds(now time.Time, window time.Duration) int64 {
	windowNanoseconds := window.Nanoseconds()
	if windowNanoseconds <= 0 {
		return 1
	}
	remainingNanoseconds := windowNanoseconds - now.UnixNano()%windowNanoseconds
	seconds := remainingNanoseconds / time.Second.Nanoseconds()
	if remainingNanoseconds%time.Second.Nanoseconds() != 0 {
		seconds++
	}
	return max(1, seconds)
}

func RateLimitClientKey(clientIP string) string {
	address, ok := parseRequestAddress(clientIP)
	if !ok {
		return clientIP
	}
	address = address.Unmap()
	if address.Is6() {
		prefix, err := address.Prefix(64)
		if err == nil {
			return prefix.Masked().String()
		}
	}
	return address.String()
}
