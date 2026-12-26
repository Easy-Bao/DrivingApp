import { describe, expect, it, vi } from 'vitest'
import { installFakeAuthServer } from '../../support/fake-auth-server'

const SESSION_STORAGE_KEY = 'easyride_console_session_v2'

describe('auth session', () => {
  it('fails closed into a signed-out session when persisted session JSON is corrupt', async () => {
    window.localStorage.setItem(SESSION_STORAGE_KEY, '{corrupt-json')
    vi.resetModules()

    const auth = await import('@/core/auth/auth-session')
    expect(auth.getAuthSession().locked).toBe(true)
    expect(auth.isSessionAuthenticated()).toBe(false)
  })

  it('rejects stored sessions without a refresh token or with short tokens', async () => {
    window.localStorage.setItem(
      SESSION_STORAGE_KEY,
      JSON.stringify({
        token: 'short',
        userId: '9',
        role: 'admin',
        operatorName: 'Ops',
        operatorEmail: 'ops@example.test',
        expiresAt: Date.now() + 60_000,
        locked: false,
      }),
    )
    vi.resetModules()

    const auth = await import('@/core/auth/auth-session')
    expect(auth.isSessionAuthenticated()).toBe(false)
  })

  it('persists authenticated sessions in localStorage across reloads and migrates sessionStorage', async () => {
    window.localStorage.clear()
    const stored = JSON.stringify({
      token: 'persisted-access-token-1234',
      refreshToken: 'persisted-refresh-token-1234',
      userId: '9',
      role: 'admin',
      operatorName: 'Ops Admin',
      operatorEmail: 'ops@example.test',
      expiresAt: Date.now() + 60_000,
      locked: false,
    })
    window.sessionStorage.setItem(SESSION_STORAGE_KEY, stored)
    vi.resetModules()

    const auth = await import('@/core/auth/auth-session')
    expect(auth.isSessionAuthenticated()).toBe(true)
    expect(auth.getAuthSession().operatorEmail).toBe('ops@example.test')
    expect(window.localStorage.getItem(SESSION_STORAGE_KEY)).toBe(stored)
    expect(window.sessionStorage.getItem(SESSION_STORAGE_KEY)).toBeNull()
  })

  it('signs in with the admin login and loads the operator from the server', async () => {
    const auth = await import('@/core/auth/auth-session')
    auth.lockAuthSession()
    const { calls } = installFakeAuthServer()

    const result = await auth.signInWithPassword(' Ops@Example.test ', 'secret-8')

    expect(result).toEqual({ ok: true })
    expect(calls[0]!.url).toMatch(/\/v1\/auth\/admin\/login$/)
    expect(JSON.parse(String(calls[0]!.init?.body))).toEqual({
      email: 'ops@example.test',
      password: 'secret-8',
    })
    expect(auth.isSessionAuthenticated()).toBe(true)
    expect(auth.getAuthSession()).toMatchObject({
      userId: '9',
      operatorName: 'Ops Admin',
      operatorEmail: 'ops@example.test',
      role: 'admin',
      refreshToken: 'refresh-token-1',
    })
    expect(auth.getAuthSession().expiresAt).toBeGreaterThan(Date.now())
  })

  it('explains wrong passwords and accounts without admin access', async () => {
    const auth = await import('@/core/auth/auth-session')
    auth.lockAuthSession()

    installFakeAuthServer({ loginStatus: 401 })
    expect(await auth.signInWithPassword('ops@example.test', 'wrong')).toEqual({
      ok: false,
      error: 'Email or password is incorrect.',
    })

    installFakeAuthServer({ meStatus: 403 })
    expect(await auth.signInWithPassword('rider@example.test', 'secret-8')).toEqual({
      ok: false,
      error: 'This account does not have admin access.',
    })
    expect(auth.isSessionAuthenticated()).toBe(false)
  })

  it('refreshes tokens once for concurrent callers and locks when refresh is refused', async () => {
    const auth = await import('@/core/auth/auth-session')
    auth.startSessionForTesting()
    const { calls } = installFakeAuthServer()

    const [first, second] = await Promise.all([
      auth.refreshAuthSession(),
      auth.refreshAuthSession(),
    ])
    expect(first && second).toBe(true)
    expect(calls.filter((call) => call.url.endsWith('/v1/auth/refresh'))).toHaveLength(1)
    expect(auth.getAuthSession().refreshToken).toBe('refresh-token-2')

    installFakeAuthServer({ refreshStatus: 401 })
    expect(await auth.refreshAuthSession()).toBe(false)
    expect(auth.isSessionAuthenticated()).toBe(false)
  })

  it('signs out on the server and locks the session', async () => {
    const auth = await import('@/core/auth/auth-session')
    auth.startSessionForTesting()
    const { calls } = installFakeAuthServer()

    await auth.signOut()

    expect(auth.isSessionAuthenticated()).toBe(false)
    const logout = calls.find((call) => call.url.endsWith('/v1/auth/logout'))
    expect(JSON.parse(String(logout?.init?.body))).toEqual({
      refreshToken: 'test-refresh-token-admin',
    })
  })
})
