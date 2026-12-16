import { describe, expect, it } from 'vitest'
import { hasConsoleAccess, isSafeRouteParam, sanitizeRedirectPath } from '@/core'

describe('console access', () => {
  it('only lets admin sessions in', () => {
    expect(hasConsoleAccess('admin')).toBe(true)
    expect(hasConsoleAccess(null)).toBe(false)
    expect(hasConsoleAccess(undefined)).toBe(false)
  })

  it('keeps redirects inside the console', () => {
    expect(sanitizeRedirectPath('/payments/settlements')).toBe('/payments/settlements')
    expect(sanitizeRedirectPath('https://evil.test')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('//evil.test')).toBe('/dashboard/overview')
    expect(sanitizeRedirectPath('/auth/login')).toBe('/dashboard/overview')
    expect(isSafeRouteParam('STL-16')).toBe(true)
    expect(isSafeRouteParam('../etc')).toBe(false)
  })
})
