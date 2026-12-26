import { readonly, ref } from 'vue'
import { resolveApiUrl } from '@/core/http/api-url'

export type OperatorRole = 'admin'

export interface AuthSession {
  token: string | null
  refreshToken: string | null
  userId: string | null
  operatorName: string
  operatorEmail: string
  role: OperatorRole | null
  expiresAt: number
  locked: boolean
}

export type SignInResult = { ok: true } | { ok: false; error: string }

const STORAGE_KEY = 'easyride_console_session_v2'
const LEGACY_STORAGE_KEYS = ['easyride_console_session_v1']
const DEFAULT_ACCESS_LIFETIME_MS = 15 * 60 * 1000
const REFRESH_MARGIN_MS = 30 * 1000
const VALID_ROLES = new Set<OperatorRole>(['admin'])

function emptySession(previous?: Partial<AuthSession>): AuthSession {
  return {
    token: null,
    refreshToken: null,
    userId: null,
    operatorName: typeof previous?.operatorName === 'string' ? previous.operatorName : '',
    operatorEmail: typeof previous?.operatorEmail === 'string' ? previous.operatorEmail : '',
    role: null,
    expiresAt: 0,
    locked: true,
  }
}

function localStore(): Storage | null {
  if (typeof window === 'undefined') return null
  try {
    const store = window.localStorage
    if (store && typeof store.getItem === 'function' && typeof store.setItem === 'function') {
      return store
    }
  } catch {
    return null
  }
  return null
}

function sessionStore(): Storage | null {
  if (typeof window === 'undefined') return null
  try {
    const store = window.sessionStorage
    if (store && typeof store.getItem === 'function' && typeof store.setItem === 'function') {
      return store
    }
  } catch {
    return null
  }
  return null
}

function storage(): Storage | null {
  return localStore() ?? sessionStore()
}

function persistSession(session: AuthSession): void {
  try {
    storage()?.setItem(STORAGE_KEY, JSON.stringify(session))
    const fallback = sessionStore()
    if (fallback && fallback !== storage()) {
      fallback.removeItem(STORAGE_KEY)
    }
  } catch {
    return
  }
}

function nonEmpty(value: unknown): value is string {
  return typeof value === 'string' && value.trim().length > 0
}

function parseStoredSession(raw: string): AuthSession | null {
  const parsed = JSON.parse(raw) as unknown
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
    return null
  }
  const record = parsed as Partial<AuthSession>
  if (
    record.locked !== true &&
    nonEmpty(record.token) &&
    record.token.trim().length >= 16 &&
    nonEmpty(record.refreshToken) &&
    nonEmpty(record.userId) &&
    nonEmpty(record.operatorEmail) &&
    typeof record.operatorName === 'string' &&
    typeof record.role === 'string' &&
    VALID_ROLES.has(record.role as OperatorRole) &&
    typeof record.expiresAt === 'number' &&
    Number.isFinite(record.expiresAt)
  ) {
    return {
      token: record.token.trim(),
      refreshToken: record.refreshToken.trim(),
      userId: record.userId.trim(),
      operatorName: record.operatorName.trim(),
      operatorEmail: record.operatorEmail.trim(),
      role: record.role as OperatorRole,
      expiresAt: record.expiresAt,
      locked: false,
    }
  }
  return emptySession(record)
}

function loadInitialSession(): AuthSession {
  const store = storage()
  if (!store) return emptySession()
  try {
    for (const key of LEGACY_STORAGE_KEYS) {
      store.removeItem(key)
      sessionStore()?.removeItem(key)
    }
    let raw = store.getItem(STORAGE_KEY)
    const fallback = sessionStore()
    if (!raw && fallback && fallback !== store) {
      const legacySessionRaw = fallback.getItem(STORAGE_KEY)
      if (legacySessionRaw) {
        raw = legacySessionRaw
        store.setItem(STORAGE_KEY, legacySessionRaw)
        fallback.removeItem(STORAGE_KEY)
      }
    }
    if (!raw) return emptySession()
    const restored = parseStoredSession(raw)
    if (!restored) {
      store.removeItem(STORAGE_KEY)
      return emptySession()
    }
    return restored
  } catch {
    store.removeItem(STORAGE_KEY)
    return emptySession()
  }
}

const sessionState = ref<AuthSession>(loadInitialSession())
let refreshInFlight: Promise<boolean> | null = null

if (typeof window !== 'undefined' && typeof window.addEventListener === 'function') {
  window.addEventListener('storage', (event) => {
    if (event.key !== STORAGE_KEY && event.key !== null) return
    sessionState.value = loadInitialSession()
  })
}

export function getAuthSession(): AuthSession {
  return sessionState.value
}

export function useAuthSession() {
  return readonly(sessionState)
}

export function isSessionAuthenticated(): boolean {
  const current = sessionState.value
  return (
    !current.locked &&
    !!current.token &&
    !!current.refreshToken &&
    !!current.userId &&
    !!current.role &&
    VALID_ROLES.has(current.role)
  )
}

export function accessTokenNeedsRefresh(now = Date.now()): boolean {
  return isSessionAuthenticated() && sessionState.value.expiresAt - REFRESH_MARGIN_MS <= now
}

export function tokenExpiry(token: string, now = Date.now()): number {
  const payload = token.split('.')[1]
  if (!payload) return now + DEFAULT_ACCESS_LIFETIME_MS
  try {
    const normalized = payload.replace(/-/g, '+').replace(/_/g, '/')
    const padded = normalized.padEnd(normalized.length + ((4 - (normalized.length % 4)) % 4), '=')
    const claims = JSON.parse(atob(padded)) as { exp?: unknown }
    if (typeof claims.exp === 'number' && Number.isFinite(claims.exp)) {
      return claims.exp * 1000
    }
  } catch {
    return now + DEFAULT_ACCESS_LIFETIME_MS
  }
  return now + DEFAULT_ACCESS_LIFETIME_MS
}

function setSession(next: AuthSession): void {
  sessionState.value = next
  persistSession(next)
}

export function lockAuthSession(): void {
  refreshInFlight = null
  setSession(emptySession(sessionState.value))
}

async function postJson(endpoint: string, body: unknown, token?: string): Promise<Response> {
  const headers: Record<string, string> = {
    Accept: 'application/json',
    'Content-Type': 'application/json',
  }
  if (token) headers.Authorization = `Bearer ${token}`
  return fetch(resolveApiUrl(endpoint), {
    method: 'POST',
    headers,
    body: JSON.stringify(body),
  })
}

async function readJson(response: Response): Promise<Record<string, unknown>> {
  try {
    const parsed = (await response.json()) as unknown
    return parsed && typeof parsed === 'object' ? (parsed as Record<string, unknown>) : {}
  } catch {
    return {}
  }
}

function sessionTokens(
  payload: Record<string, unknown>,
): { token: string; refreshToken: string } | null {
  const data = payload.data
  if (!data || typeof data !== 'object') return null
  const record = data as Record<string, unknown>
  if (!nonEmpty(record.token) || !nonEmpty(record.refreshToken)) return null
  return { token: record.token, refreshToken: record.refreshToken }
}

function serverMessage(payload: Record<string, unknown>): string | null {
  const message = payload.message ?? payload.error
  return nonEmpty(message) ? message.trim() : null
}

async function loadOperator(token: string): Promise<{
  id: string
  name: string
  email: string
  role: OperatorRole
} | null> {
  const response = await fetch(resolveApiUrl('/v1/admin/me'), {
    headers: { Accept: 'application/json', Authorization: `Bearer ${token}` },
  })
  if (!response.ok) return null
  const payload = await readJson(response)
  const role = payload.role === 'admin' ? 'admin' : payload.role
  if (
    (typeof payload.id !== 'number' && typeof payload.id !== 'string') ||
    !nonEmpty(payload.email) ||
    typeof role !== 'string' ||
    !VALID_ROLES.has(role as OperatorRole)
  ) {
    return null
  }
  return {
    id: String(payload.id),
    name: typeof payload.name === 'string' ? payload.name.trim() : '',
    email: payload.email.trim(),
    role: role as OperatorRole,
  }
}

export async function signInWithPassword(email: string, password: string): Promise<SignInResult> {
  const normalizedEmail = email.trim().toLowerCase()
  if (!normalizedEmail.includes('@')) {
    return { ok: false, error: 'Enter your admin email address.' }
  }
  if (!password) {
    return { ok: false, error: 'Enter your password.' }
  }
  let response: Response
  try {
    response = await postJson('/v1/auth/admin/login', {
      email: normalizedEmail,
      password,
    })
  } catch {
    return { ok: false, error: 'Unable to reach the server. Check your connection and try again.' }
  }
  const payload = await readJson(response)
  if (!response.ok) {
    if (response.status === 401) return { ok: false, error: 'Email or password is incorrect.' }
    if (response.status === 429) {
      return { ok: false, error: 'Too many attempts. Wait a moment and try again.' }
    }
    return { ok: false, error: serverMessage(payload) ?? 'Unable to sign in. Try again.' }
  }
  const tokens = sessionTokens(payload)
  if (!tokens) return { ok: false, error: 'Unable to sign in. Try again.' }
  let operator: Awaited<ReturnType<typeof loadOperator>>
  try {
    operator = await loadOperator(tokens.token)
  } catch {
    operator = null
  }
  if (!operator) {
    return { ok: false, error: 'This account does not have admin access.' }
  }
  setSession({
    token: tokens.token,
    refreshToken: tokens.refreshToken,
    userId: operator.id,
    operatorName: operator.name,
    operatorEmail: operator.email,
    role: operator.role,
    expiresAt: tokenExpiry(tokens.token),
    locked: false,
  })
  return { ok: true }
}

export function refreshAuthSession(): Promise<boolean> {
  const current = sessionState.value
  if (!isSessionAuthenticated() || !current.refreshToken) return Promise.resolve(false)
  if (refreshInFlight) return refreshInFlight
  const refreshToken = current.refreshToken
  refreshInFlight = (async () => {
    try {
      const response = await postJson('/v1/auth/refresh', { refreshToken })
      const payload = await readJson(response)
      const tokens = response.ok ? sessionTokens(payload) : null
      if (!tokens) {
        if (response.status === 401 || response.status === 403) lockAuthSession()
        return false
      }
      if (sessionState.value.refreshToken !== refreshToken) return isSessionAuthenticated()
      setSession({
        ...sessionState.value,
        token: tokens.token,
        refreshToken: tokens.refreshToken,
        expiresAt: tokenExpiry(tokens.token),
      })
      return true
    } catch {
      return false
    } finally {
      refreshInFlight = null
    }
  })()
  return refreshInFlight
}

export async function signOut(): Promise<void> {
  const { token, refreshToken } = sessionState.value
  lockAuthSession()
  if (!refreshToken) return
  try {
    await postJson('/v1/auth/logout', { refreshToken }, token ?? undefined)
  } catch {
    return
  }
}

export function setAuthSessionForTesting(session: Partial<AuthSession>): void {
  setSession({ ...sessionState.value, ...session })
}

export function startSessionForTesting(): void {
  setSession({
    token: 'test-access-token-admin',
    refreshToken: 'test-refresh-token-admin',
    userId: '1',
    operatorName: 'Admin Operator',
    operatorEmail: 'admin@example.test',
    role: 'admin',
    expiresAt: Date.now() + DEFAULT_ACCESS_LIFETIME_MS,
    locked: false,
  })
}

export function updateSessionOperator(patch: { operatorName: string }): void {
  if (!isSessionAuthenticated()) return
  setSession({ ...sessionState.value, operatorName: patch.operatorName.trim() })
}

export function replaceSessionTokens(token: string, refreshToken: string): void {
  if (!isSessionAuthenticated() || !nonEmpty(token) || !nonEmpty(refreshToken)) return
  setSession({ ...sessionState.value, token, refreshToken, expiresAt: tokenExpiry(token) })
}
