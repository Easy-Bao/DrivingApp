package middleware

import (
	"context"
	"net/http"
	"strconv"
	"strings"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type contextKey string

const _identityKey contextKey = "authenticated_identity"

const _principalKey contextKey = "authenticated_principal"

type Principal struct {
	UserID int
	Role   string
}

func RequireAuth(tokenManager *security.TokenManager) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			authenticatedRequest, ok := authenticateRequest(request, tokenManager)
			if !ok {
				response.Error(writer, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
				return
			}
			next.ServeHTTP(writer, authenticatedRequest)
		})
	}
}

func OptionalAuth(tokenManager *security.TokenManager) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			if strings.TrimSpace(request.Header.Get("Authorization")) == "" {
				next.ServeHTTP(writer, request)
				return
			}
			authenticatedRequest, ok := authenticateRequest(request, tokenManager)
			if !ok {
				response.Error(writer, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
				return
			}
			next.ServeHTTP(writer, authenticatedRequest)
		})
	}
}

func authenticateRequest(request *http.Request, tokenManager *security.TokenManager) (*http.Request, bool) {
	identity, ok := IdentityFromRequest(request, tokenManager)
	if !ok {
		return nil, false
	}
	userID, err := strconv.Atoi(identity.Subject)
	if err != nil || userID <= 0 {
		return nil, false
	}
	contextValue := context.WithValue(request.Context(), _identityKey, identity)
	contextValue = context.WithValue(contextValue, _principalKey, Principal{UserID: userID, Role: identity.Role})
	return request.WithContext(contextValue), true
}

func RequireRole(roles ...string) func(http.Handler) http.Handler {
	allowed := make(map[string]struct{}, len(roles))
	for _, role := range roles {
		if role = strings.TrimSpace(role); role != "" {
			allowed[role] = struct{}{}
		}
	}
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			principal, ok := PrincipalFromRequest(request)
			if !ok {
				response.Error(writer, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
				return
			}
			if _, ok := allowed[principal.Role]; !ok {
				response.Error(writer, http.StatusForbidden, "You do not have permission to access this resource.")
				return
			}
			next.ServeHTTP(writer, request)
		})
	}
}

func RequireAdmin(authorizer *security.AdminAuthorizer) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			principal, ok := PrincipalFromRequest(request)
			if !ok {
				response.Error(writer, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
				return
			}
			isAdmin := principal.Role == security.RoleAdmin ||
				(authorizer != nil && authorizer.IsAdmin(strconv.Itoa(principal.UserID)))
			if !isAdmin {
				response.Error(writer, http.StatusForbidden, "You do not have permission to access this resource.")
				return
			}
			next.ServeHTTP(writer, request)
		})
	}
}

func IdentityFromRequest(request *http.Request, tokenManager *security.TokenManager) (security.Identity, bool) {
	if request == nil {
		return security.Identity{}, false
	}
	if identity, ok := Identity(request); ok {
		return identity, true
	}
	if tokenManager == nil {
		return security.Identity{}, false
	}
	rawToken, ok := BearerToken(request.Header.Get("Authorization"))
	if !ok {
		return security.Identity{}, false
	}
	identity, err := tokenManager.VerifyIdentity(rawToken)
	return identity, err == nil && identity.Subject != ""
}

func AuthenticatedUserID(request *http.Request, tokenManager *security.TokenManager) (int, bool) {
	if request == nil {
		return 0, false
	}
	if principal, ok := PrincipalFromRequest(request); ok {
		return principal.UserID, true
	}
	identity, ok := IdentityFromRequest(request, tokenManager)
	if !ok {
		return 0, false
	}
	userID, err := strconv.Atoi(identity.Subject)
	if err != nil || userID <= 0 {
		return 0, false
	}
	return userID, true
}

func BearerToken(header string) (string, bool) {
	parts := strings.Fields(header)
	if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") {
		return "", false
	}
	token := parts[1]
	return token, token != ""
}

func Identity(request *http.Request) (security.Identity, bool) {
	if request == nil {
		return security.Identity{}, false
	}
	identity, ok := request.Context().Value(_identityKey).(security.Identity)
	return identity, ok && identity.Subject != ""
}

func Subject(request *http.Request) (string, bool) {
	identity, ok := Identity(request)
	return identity.Subject, ok
}

func PrincipalFromRequest(request *http.Request) (Principal, bool) {
	if request == nil {
		return Principal{}, false
	}
	principal, ok := request.Context().Value(_principalKey).(Principal)
	return principal, ok && principal.UserID > 0
}

func PrincipalUserID(request *http.Request) (int, bool) {
	principal, ok := PrincipalFromRequest(request)
	return principal.UserID, ok
}
