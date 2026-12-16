import type { RouteLocationNormalized, RouteLocationRaw, Router } from 'vue-router'
import {
  getAuthSession,
  hasConsoleAccess,
  isSafeRouteParam,
  isSessionAuthenticated,
  sanitizeRedirectPath,
} from '@/core'
import { ROUTE_NAMES } from '@/shared/routing'

export { isSafeRouteParam, sanitizeRedirectPath }

function validateDynamicParams(to: Pick<RouteLocationNormalized, 'params' | 'name'>): boolean {
  if (to.name === ROUTE_NAMES.notFound || !to.params) return true
  for (const [key, rawValue] of Object.entries(to.params)) {
    if (key === 'path') continue
    if (Array.isArray(rawValue)) return false
    if (!isSafeRouteParam(rawValue)) return false
  }
  return true
}

export function enforceRouteSecurity(to: RouteLocationNormalized): RouteLocationRaw | true {
  if (!validateDynamicParams(to)) {
    return { name: ROUTE_NAMES.notFound, params: { path: to.path.replace(/^\/+/, '') } }
  }

  const isPublic =
    to.matched.some((record) => record.meta?.public === true) || to.meta?.public === true
  const authenticated = isSessionAuthenticated()

  if (!isPublic && !authenticated) {
    return {
      name: ROUTE_NAMES.login,
      query: { redirect: sanitizeRedirectPath(to.fullPath) },
    }
  }

  if (to.name === ROUTE_NAMES.login && authenticated) {
    return sanitizeRedirectPath(to.query?.redirect)
  }

  if (isPublic || to.name === ROUTE_NAMES.notFound || to.name === ROUTE_NAMES.unauthorized) {
    return true
  }

  if (!hasConsoleAccess(getAuthSession().role)) {
    return { name: ROUTE_NAMES.unauthorized, query: { from: sanitizeRedirectPath(to.path) } }
  }

  return true
}

export function installRouterSecurityGuards(router: Router): void {
  router.beforeEach((to) => enforceRouteSecurity(to))
}
