export { env } from '@/core/config/env'
export { HttpClientError, httpClient, httpRequest, resolveApiUrl } from '@/core/http/http-client'
export { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'
export {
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
  type SignInResult,
} from '@/core/auth/auth-session'
export { hasConsoleAccess, isSafeRouteParam, sanitizeRedirectPath } from '@/core/auth/access-policy'
