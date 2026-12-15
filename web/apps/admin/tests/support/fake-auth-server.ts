import { vi } from 'vitest'

export function fakeAccessToken(expiresInSeconds = 900): string {
  const encode = (value: object) =>
    btoa(JSON.stringify(value)).replace(/=+$/, '').replace(/\+/g, '-').replace(/\//g, '_')
  const exp = Math.floor(Date.now() / 1000) + expiresInSeconds
  return `${encode({ alg: 'HS256', typ: 'JWT' })}.${encode({ sub: '9', role: 'admin', exp })}.signature`
}

export function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  })
}

export interface FakeAuthServerOptions {
  loginStatus?: number
  meStatus?: number
  refreshStatus?: number
}

export function installFakeAuthServer(options: FakeAuthServerOptions = {}) {
  const calls: { url: string; init?: RequestInit }[] = []
  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = String(input)
    calls.push({ url, init })
    if (url.endsWith('/v1/auth/admin/login')) {
      const status = options.loginStatus ?? 200
      if (status !== 200) return jsonResponse({ message: 'email or password is incorrect' }, status)
      return jsonResponse({
        success: true,
        data: { token: fakeAccessToken(), refreshToken: 'refresh-token-1' },
      })
    }
    if (url.endsWith('/v1/admin/me')) {
      const status = options.meStatus ?? 200
      if (status !== 200) return jsonResponse({ message: 'forbidden' }, status)
      return jsonResponse({ id: 9, name: 'Ops Admin', email: 'ops@example.test', role: 'admin' })
    }
    if (url.endsWith('/v1/auth/refresh')) {
      const status = options.refreshStatus ?? 200
      if (status !== 200) return jsonResponse({ message: 'invalid refresh token' }, status)
      return jsonResponse({
        success: true,
        data: { token: fakeAccessToken(), refreshToken: 'refresh-token-2' },
      })
    }
    if (url.endsWith('/v1/auth/logout')) {
      return new Response(null, { status: 204 })
    }
    return jsonResponse({ message: 'not found' }, 404)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, calls }
}
