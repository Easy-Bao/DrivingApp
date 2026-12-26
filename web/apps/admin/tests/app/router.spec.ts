import { beforeEach, describe, expect, it } from 'vitest'
import router from '@/app/router'
import { allNavigationItems, navigationGroups, pinnedNavItems } from '@/app/navigation/menu'
import { moduleRoutes, routeModules } from '@/app/router/modules'
import { ROUTE_NAMES } from '@/shared/routing'
import { sanitizeRedirectPath } from '@/app/router/guards'
import {
  lockAuthSession,
  startSessionForTesting,
  setAuthSessionForTesting,
} from '@/core/auth/auth-session'

describe('router security guards', () => {
  beforeEach(() => {
    startSessionForTesting()
  })

  it('resolves every sidebar navigation item path to a valid named route for admin', () => {
    expect(allNavigationItems.length).toBeGreaterThan(20)

    for (const item of allNavigationItems) {
      const resolved = router.resolve(item.path)
      expect(resolved.name, `Missing route for sidebar path ${item.path}`).toBeTruthy()
      expect(resolved.name, `Sidebar path ${item.path} hit 404 fallback`).not.toBe(
        ROUTE_NAMES.notFound,
      )
    }
  })

  it('redirects legacy configuration and governance routes to their new independent namespaces', async () => {
    const legacyPairs = [
      ['/payments', '/payments/top-ups'],
      ['/payments/settlements', '/payments/top-ups'],
      ['/payments/transactions', '/payments/top-up-history'],
      ['/payments/wallet', '/users/drivers'],
      ['/payments/fare-pricing', '/config/fare-pricing'],
      ['/payments/commission-settings', '/config/fare-pricing'],
      ['/config/commissions', '/config/fare-pricing'],
      ['/config/dispatch-policy', '/config/fare-pricing'],
      ['/config/app-system', '/config/fare-pricing'],
      ['/settings', '/config/fare-pricing'],
      ['/settings/audit-logs', '/admin/audit-logs'],
      ['/users/operators', '/admin/operators'],
      ['/users/roles', '/admin/operators'],
      ['/admin/roles', '/admin/operators'],
    ] as const

    for (const [legacy, expected] of legacyPairs) {
      await router.push(legacy)
      expect(router.currentRoute.value.path, `Expected ${legacy} -> ${expected}`).toBe(expected)
    }
  })

  it('marks detail routes with detail transition metadata and sends unknown paths to not-found', () => {
    const detailPaths = ['/users/driver-applications/APP-901']

    for (const path of detailPaths) {
      const resolved = router.resolve(path)
      expect(resolved.meta.isDetail, `Expected meta.isDetail on ${path}`).toBe(true)
    }

    const unknown = router.resolve('/legacy/retired-section')
    expect(unknown.name).toBe(ROUTE_NAMES.notFound)
  })

  it('redirects root path to the executive overview route', async () => {
    await router.push('/')
    await router.isReady()
    expect(router.currentRoute.value.path).toBe('/dashboard/overview')
  })

  it('blocks protected routes when the session is locked or has no refresh token', async () => {
    lockAuthSession()
    await router.push('/payments/top-ups')
    expect(router.currentRoute.value.name).toBe(ROUTE_NAMES.login)
    expect(router.currentRoute.value.query.redirect).toBe('/payments/top-ups')

    startSessionForTesting()
    setAuthSessionForTesting({ refreshToken: null })
    await router.push('/config/app-system')
    expect(router.currentRoute.value.name).toBe(ROUTE_NAMES.login)
  })

  it('neutralizes open-redirect and unsafe route parameter injection attempts', async () => {
    expect(sanitizeRedirectPath('//evil.com')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('https://evil.com/phish')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('javascript:alert(1)')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('/\\phish')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('/auth/login')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('/payments/settlements?tab=pending')).toBe(
      '/payments/settlements?tab=pending',
    )

    await router.push('/auth/login?redirect=//evil.com')
    expect(router.currentRoute.value.path).toBe('/dashboard/overview')

    await router.push('/users/driver-applications/bad..id')
    expect(router.currentRoute.value.name).toBe(ROUTE_NAMES.notFound)

    await router.push('/users/driver-applications/<script>')
    expect(router.currentRoute.value.name).toBe(ROUTE_NAMES.notFound)

    await router.push('/users/driver-applications/32')
    expect(router.currentRoute.value.name).toBe('driver-application')
  })

  it('lets an admin open every section', async () => {
    for (const [path, name] of [
      ['/config/fare-pricing', 'fare-pricing'],
      ['/admin/audit-logs', 'audit-logs'],
      ['/users/drivers', 'drivers'],
    ] as const) {
      await router.push(path)
      expect(router.currentRoute.value.name).toBe(name)
    }
  })
})

describe('route modules', () => {
  it('give every route a unique name and path', () => {
    const names = moduleRoutes.map((route) => String(route.name))
    const paths = moduleRoutes.map((route) => route.path)
    expect(new Set(names).size).toBe(names.length)
    expect(new Set(paths).size).toBe(paths.length)
    expect(names).not.toContain('undefined')
  })

  it('send every old link to a real page', () => {
    for (const module of routeModules) {
      for (const [legacy, target] of Object.entries(module.redirects ?? {})) {
        const resolved = router.resolve(target)
        expect(resolved.name, `${module.id} sends ${legacy} to ${target}`).not.toBe(
          ROUTE_NAMES.notFound,
        )
        expect(moduleRoutes.some((route) => route.path === legacy)).toBe(false)
      }
    }
  })

  it('build the menu from the pages each feature declares', () => {
    expect(pinnedNavItems.map((item) => item.id)).toEqual(['overview'])
    for (const group of navigationGroups) {
      expect(group.items.length, `${group.id} has pages`).toBeGreaterThan(0)
    }
    expect(
      navigationGroups.find((group) => group.id === 'governance')?.items.map((item) => item.id),
    ).toEqual(['operators', 'audit-logs'])
  })
})
