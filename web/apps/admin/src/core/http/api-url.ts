import { env } from '@/core/config/env'

export function resolveApiUrl(endpoint: string): string {
  if (/^https?:\/\//i.test(endpoint)) {
    return endpoint
  }
  const base = env.apiBaseUrl.replace(/\/+$/, '')
  const normalizedPath = endpoint.startsWith('/') ? endpoint : `/${endpoint}`
  return `${base}${normalizedPath}`
}
