import { HttpClientError } from '@/core/http/http-client'

export const OFFLINE_ERROR = 'You are offline. Check your connection and try again.'
export const SESSION_ENDED_ERROR = 'Your session ended. Sign in again.'
export const FORBIDDEN_ERROR = 'Your account cannot do this.'
export const RATE_LIMITED_ERROR = 'Too many attempts. Wait a moment and try again.'

function isOffline(): boolean {
  return typeof navigator !== 'undefined' && navigator.onLine === false
}

function toSentence(message: string): string {
  const trimmed = message.trim()
  return trimmed ? trimmed.charAt(0).toUpperCase() + trimmed.slice(1) : trimmed
}

export function describeError(error: unknown, fallback: string): string {
  if (!(error instanceof HttpClientError)) {
    return isOffline() ? OFFLINE_ERROR : fallback
  }
  if (error.status === 401) return SESSION_ENDED_ERROR
  if (error.status === 403) return FORBIDDEN_ERROR
  if (error.status === 429) return RATE_LIMITED_ERROR
  const hasServerMessage = Boolean(error.details) && typeof error.details === 'object'
  return hasServerMessage && error.message.trim() ? toSentence(error.message) : fallback
}
