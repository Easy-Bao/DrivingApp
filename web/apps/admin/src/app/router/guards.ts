import type { RouteLocationNormalized, RouteLocationRaw, Router } from 'vue-router'
import {
  getAuthSession,
  hasConsoleAccess,
  isSafeRouteParam,
  isSessionAuthenticated,
  sanitizeRedirectPath,
} from '@/core'

export { isSafeRouteParam, sanitizeRedirectPath }

function validateDynamicParams(to: Pick<RouteLocationNormalized, 'params' | 'name'>): boolean {
  if (to.name === '/[...path]' || !to.params) return true
  for (const [key, rawValue] of Object.entries(to.params)) {
    if (key === 'path') continue
    if (Array.isArray(rawValue)) return false
    if (!isSafeRouteParam(rawValue)) return false
  }
  return true
}

export function enforceRouteSecurity(to: RouteLocationNormalized): RouteLocationRaw | true {
  if (!validateDynamicParams(to)) {
    return { name: '/[...path]', params: { path: to.path.replace(/^\/+/, '') } }
  }

  const isPublic =
    to.matched.some((record) => record.meta?.public === true) || to.meta?.public === true
  const authenticated = isSessionAuthenticated()

  if (!isPublic && !authenticated) {
    return {
      name: '/auth/login',
      query: { redirect: sanitizeRedirectPath(to.fullPath) },
    }
  }

  if (to.name === '/auth/login' && authenticated) {
    return sanitizeRedirectPath(to.query?.redirect)
  }

  if (isPublic || to.name === '/[...path]' || to.name === '/unauthorized') {
    return true
  }

  if (!hasConsoleAccess(getAuthSession().role)) {
    return { name: '/unauthorized', query: { from: sanitizeRedirectPath(to.path) } }
  }

  return true
}

export function installRouterSecurityGuards(router: Router): void {
  router.beforeEach((to) => enforceRouteSecurity(to))
}
