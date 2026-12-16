import { afterEach, describe, expect, it, vi } from 'vitest'
import { HttpClientError } from '@/core/http/http-client'
import {
  FORBIDDEN_ERROR,
  OFFLINE_ERROR,
  RATE_LIMITED_ERROR,
  SESSION_ENDED_ERROR,
  actionFailure,
  attemptAction,
  describeError,
} from '@/shared'

const fallback = 'Unable to save. Try again.'

describe('describeError', () => {
  afterEach(() => {
    vi.restoreAllMocks()
  })

  it('shows clear validation messages from the server as sentences', () => {
    const error = new HttpClientError('reason is required', 400, { message: 'reason is required' })
    expect(describeError(error, fallback)).toBe('Reason is required')
  })

  it('uses plain messages for session, access and rate limits', () => {
    expect(describeError(new HttpClientError('x', 401, {}), fallback)).toBe(SESSION_ENDED_ERROR)
    expect(describeError(new HttpClientError('x', 403, {}), fallback)).toBe(FORBIDDEN_ERROR)
    expect(describeError(new HttpClientError('x', 429, {}), fallback)).toBe(RATE_LIMITED_ERROR)
  })

  it('shows outage messages from the server and hides unreadable ones', () => {
    const outage = new HttpClientError('Accounts are temporarily unavailable.', 500, {
      message: 'Accounts are temporarily unavailable.',
    })
    expect(describeError(outage, fallback)).toBe('Accounts are temporarily unavailable.')
    expect(describeError(new HttpClientError('<html>', 400, '<html>'), fallback)).toBe(fallback)
    expect(describeError(new Error('boom'), fallback)).toBe(fallback)
  })

  it('says when the browser is offline', () => {
    vi.spyOn(navigator, 'onLine', 'get').mockReturnValue(false)
    expect(describeError(new TypeError('Failed to fetch'), fallback)).toBe(OFFLINE_ERROR)
  })
})

describe('attemptAction', () => {
  it('returns the value of a task that succeeds', async () => {
    await expect(attemptAction(async () => 42, fallback)).resolves.toEqual({ ok: true, value: 42 })
  })

  it('turns a thrown error into a readable failure', async () => {
    const result = await attemptAction(async () => {
      throw new HttpClientError('note is too long', 422, { message: 'note is too long' })
    }, fallback)
    expect(result).toEqual(actionFailure('Note is too long'))
  })
})
