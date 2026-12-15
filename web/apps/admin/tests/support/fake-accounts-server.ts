import { vi } from 'vitest'
import type { ManagedDriverPayload, ManagedRiderPayload } from '@/features/users'

export function driverPayload(overrides: Partial<ManagedDriverPayload> = {}): ManagedDriverPayload {
  return {
    id: 32,
    name: 'Brandon Lee',
    email: 'brandon@example.test',
    phone: '+639171112233',
    verified: true,
    joined_at: '2026-12-01T02:00:00Z',
    vehicle_type: 'Tricycle',
    plate_number: '6184-ND',
    rating: 4.8,
    rating_count: 12,
    online: true,
    wallet_balance: 42050,
    completed_trips: 17,
    account_status: 'active',
    suspension_reason: '',
    suspended_at: null,
    ...overrides,
  }
}

export function riderPayload(overrides: Partial<ManagedRiderPayload> = {}): ManagedRiderPayload {
  return {
    id: 4,
    name: 'Althea Villanueva',
    email: 'althea@example.test',
    phone: '+639358124091',
    joined_at: '2026-11-20T02:00:00Z',
    completed_trips: 9,
    cancelled_trips: 2,
    spend_amount: 31500,
    rating: 4.5,
    rating_count: 3,
    account_status: 'active',
    suspension_reason: '',
    suspended_at: null,
    ...overrides,
  }
}

export function installFakeAccountsServer(
  initial: { drivers?: ManagedDriverPayload[]; riders?: ManagedRiderPayload[] } = {},
) {
  const accounts = {
    drivers: new Map((initial.drivers ?? []).map((item) => [item.id, structuredClone(item)])),
    riders: new Map((initial.riders ?? []).map((item) => [item.id, structuredClone(item)])),
  }
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const path = new URL(String(input), 'http://localhost').pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    const list = /^\/v1\/admin\/(drivers|riders)$/.exec(path)
    if (method === 'GET' && list) {
      const kind = list[1] as 'drivers' | 'riders'
      return json({ items: [...accounts[kind].values()], has_more: false })
    }
    const action = /^\/v1\/admin\/(drivers|riders)\/(\d+)\/(suspend|reactivate)$/.exec(path)
    if (method === 'POST' && action) {
      const kind = action[1] as 'drivers' | 'riders'
      const account = accounts[kind].get(Number(action[2]))
      if (!account) return json({ message: 'This account was not found.' }, 404)
      if (action[3] === 'suspend') {
        const reason = String((JSON.parse(String(init?.body)) as { reason?: string }).reason ?? '')
        if (!reason.trim()) return json({ message: 'Add a reason for the suspension.' }, 422)
        if (account.account_status === 'suspended') {
          return json({ message: 'This account is already suspended.' }, 409)
        }
        account.account_status = 'suspended'
        account.suspension_reason = reason.trim()
        account.suspended_at = '2026-12-15T03:00:00Z'
      } else {
        if (account.account_status !== 'suspended') {
          return json({ message: 'This account is not suspended.' }, 409)
        }
        account.account_status = 'active'
        account.suspension_reason = ''
        account.suspended_at = null
      }
      return new Response(null, { status: 204 })
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { accounts, fetchMock }
}
