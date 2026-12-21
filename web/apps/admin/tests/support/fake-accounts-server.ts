import { vi } from 'vitest'
import type { ManagedDriverPayload, ManagedRiderPayload, OperatorPayload } from '@/features/users'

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

export function operatorPayload(overrides: Partial<OperatorPayload> = {}): OperatorPayload {
  return {
    id: 12,
    name: 'Second Admin',
    email: 'second@example.test',
    phone: '+639170000012',
    joined_at: '2026-10-01T02:00:00Z',
    last_active_at: '2026-12-16T01:00:00Z',
    action_count: 3,
    is_you: false,
    account_status: 'active',
    suspension_reason: '',
    suspended_at: null,
    ...overrides,
  }
}

type AccountKind = 'drivers' | 'riders' | 'operators'

export function installFakeAccountsServer(
  initial: {
    drivers?: ManagedDriverPayload[]
    riders?: ManagedRiderPayload[]
    operators?: OperatorPayload[]
  } = {},
  pageSize = 200,
) {
  const requests: { kind: AccountKind; search: string; cursor: string }[] = []
  const accounts = {
    drivers: new Map((initial.drivers ?? []).map((item) => [item.id, structuredClone(item)])),
    riders: new Map((initial.riders ?? []).map((item) => [item.id, structuredClone(item)])),
    operators: new Map((initial.operators ?? []).map((item) => [item.id, structuredClone(item)])),
  }
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    const list = /^\/v1\/admin\/(drivers|riders|operators)$/.exec(path)
    if (method === 'GET' && list) {
      const kind = list[1] as AccountKind
      const search = (url.searchParams.get('q') ?? '').toLowerCase()
      const cursor = url.searchParams.get('cursor') ?? ''
      requests.push({ kind, search, cursor })
      const matches = [...accounts[kind].values()].filter(
        (account) =>
          !search ||
          [account.name, account.email, account.phone].some((field) =>
            field.toLowerCase().includes(search),
          ),
      )
      const start = cursor ? matches.findIndex((account) => String(account.id) === cursor) + 1 : 0
      const items = matches.slice(start, start + pageSize)
      const hasMore = start + pageSize < matches.length
      return json({
        items,
        has_more: hasMore,
        next_cursor: hasMore ? String(items[items.length - 1]!.id) : '',
      })
    }
    const action = /^\/v1\/admin\/(drivers|riders|operators)\/(\d+)\/(suspend|reactivate)$/.exec(
      path,
    )
    if (method === 'POST' && action) {
      const kind = action[1] as AccountKind
      const account = accounts[kind].get(Number(action[2]))
      if (!account) return json({ message: 'This account was not found.' }, 404)
      if (action[3] === 'suspend') {
        if ('is_you' in account && account.is_you) {
          return json({ message: 'You cannot suspend your own account.' }, 409)
        }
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
    if (method === 'POST' && path === '/v1/admin/operators') {
      const body = JSON.parse(String(init?.body)) as { email: string; name: string; phone: string }
      const taken = [...accounts.operators.values()].some(
        (account) => account.email === body.email || account.phone === body.phone,
      )
      if (taken)
        return json({ message: 'An account with this email or phone number already exists.' }, 409)
      const id = Math.max(0, ...accounts.operators.keys()) + 1
      accounts.operators.set(
        id,
        operatorPayload({
          id,
          name: body.name,
          email: body.email,
          phone: body.phone,
          action_count: 0,
          last_active_at: null,
        }),
      )
      return json({ id, email: body.email, name: body.name }, 201)
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { accounts, fetchMock, requests }
}
