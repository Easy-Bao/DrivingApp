import { describe, expect, it, vi } from 'vitest'
import { env } from '@/core/config/env'
import { isSessionAuthenticated, startSessionForTesting } from '@/core/auth/auth-session'
import { HttpClientError, httpClient } from '@/core/http/http-client'
import { fakeAccessToken, jsonResponse } from '../../support/fake-auth-server'

describe('httpClient', () => {
  it('resolves relative endpoints against env.apiBaseUrl and handles 204 No Content safely', async () => {
    startSessionForTesting('admin')
    const fetchMock = vi.fn().mockResolvedValue(new Response(null, { status: 204 }))
    vi.stubGlobal('fetch', fetchMock)

    const result = await httpClient<void>('/api/v1/trips/7016', { method: 'DELETE' })

    expect(result).toBeUndefined()
    expect(fetchMock).toHaveBeenCalledTimes(1)
    const [url, init] = fetchMock.mock.calls[0]!
    expect(url).toBe(`${env.apiBaseUrl}/api/v1/trips/7016`)
    expect(new Headers(init?.headers).get('Authorization')).toMatch(/^Bearer /)
  })

  it('extracts structured server error messages and throws HttpClientError', async () => {
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ message: 'Invalid top-up reference number' }), {
        status: 422,
        headers: { 'Content-Type': 'application/json' },
      }),
    )
    vi.stubGlobal('fetch', fetchMock)

    await expect(
      httpClient('/api/v1/payments/topups', { method: 'POST', body: '{}' }),
    ).rejects.toMatchObject({
      name: 'HttpClientError',
      status: 422,
      message: 'Invalid top-up reference number',
    })
  })

  it('locks the session when the API and the token refresh both refuse it', async () => {
    startSessionForTesting('finance')
    expect(isSessionAuthenticated()).toBe(true)

    const fetchMock = vi.fn().mockImplementation(
      async () =>
        new Response(JSON.stringify({ error: 'Token expired' }), {
          status: 401,
          headers: { 'Content-Type': 'application/json' },
        }),
    )
    vi.stubGlobal('fetch', fetchMock)

    await expect(httpClient('/api/v1/payments/settlements')).rejects.toBeInstanceOf(HttpClientError)
    expect(isSessionAuthenticated()).toBe(false)
  })

  it('refreshes an expired token and retries the request once', async () => {
    startSessionForTesting('admin')
    let dataCalls = 0
    const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input)
      if (url.endsWith('/v1/auth/refresh')) {
        return jsonResponse({ data: { token: fakeAccessToken(), refreshToken: 'next' } })
      }
      dataCalls += 1
      return dataCalls === 1
        ? jsonResponse({ message: 'expired' }, 401)
        : jsonResponse({ users: 3 })
    })
    vi.stubGlobal('fetch', fetchMock)

    await expect(httpClient('/v1/admin/stats')).resolves.toEqual({ users: 3 })
    expect(dataCalls).toBe(2)
    expect(isSessionAuthenticated()).toBe(true)
  })
})
