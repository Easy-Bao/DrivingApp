export { env } from '@/core/config/env'
export { HttpClientError, httpClient, httpRequest, resolveApiUrl } from '@/core/http/http-client'
export {
  ROLE_PROFILES,
  getAuthSession,
  isSessionAuthenticated,
  lockAuthSession,
  refreshAuthSession,
  setAuthSessionForTesting,
  signInWithPassword,
  signOut,
  startSessionForTesting,
  replaceSessionTokens,
  updateSessionOperator,
  useAuthSession,
  type AuthSession,
  type OperatorRole,
  type RoleProfile,
  type SignInResult,
} from '@/core/auth/auth-session'
export {
  ROUTE_ACCESS_POLICY,
  canRoleAccessPath,
  getAllowedRolesForPath,
  isSafeRouteParam,
  sanitizeRedirectPath,
  type RoutePolicyRule,
} from '@/core/auth/access-policy'
