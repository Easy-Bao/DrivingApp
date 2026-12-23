import { vi } from 'vitest'
import type {
  DriverEarningsPayload,
  SettlementPayload,
  WalletLedgerPayload,
} from '@/features/payments'
import { fakeListPage } from './fake-list-page'

export function settlementPayload(overrides: Partial<SettlementPayload> = {}): SettlementPayload {
  return {
    id: 16,
    ride_id: 41,
    reference: '7016-0041',
    ride_status: 'completed',
    gross_fare: 8000,
    commission_bps: 1500,
    commission_amount: 1200,
    driver_payout_amount: 6800,
    payment_status: 'unpaid',
    cash_outcome: 'partial',
    cash_received_amount: 5000,
    cash_change_amount: 0,
    settled_at: null,
    created_at: '2026-12-14T09:10:00Z',
    completed_at: '2026-12-14T09:10:00Z',
    driver: { id: 3, name: 'Brandon Lee', phone: '+639171112233' },
    plate_number: '6184-ND',
    passenger: { id: 4, name: 'Althea Villanueva', phone: '+639358124091' },
    pickup: 'Plaza Luz',
    dropoff: 'Gaisano Mall',
    resolution: '',
    resolution_note: '',
    reviewed_at: null,
    reviewer_name: '',
    ...overrides,
  }
}

export function walletLedgerPayload(
  overrides: Partial<WalletLedgerPayload> = {},
): WalletLedgerPayload {
  return {
    id: 6,
    driver_id: 3,
    driver_name: 'Brandon Lee',
    ride_id: 40,
    reference: '7016-0040',
    amount: 2344,
    commission_amount: 413,
    kind: 'cash_trip',
    created_at: '2026-12-14T08:00:00Z',
    ...overrides,
  }
}

export function driverEarningsPayload(
  overrides: Partial<DriverEarningsPayload> = {},
): DriverEarningsPayload {
  return {
    driver_id: 3,
    name: 'Brandon Lee',
    phone: '+639171112233',
    plate_number: '6184-ND',
    account_status: 'active',
    balance: 14596,
    balance_updated_at: '2026-12-14T08:00:00Z',
    completed_trips: 17,
    paid_trips: 6,
    gross_paid: 17168,
    commission_paid: 2572,
    payout_paid: 14596,
    unconfirmed_trips: 11,
    unconfirmed_amount: 32332,
    last_trip_at: '2026-12-14T09:10:00Z',
    ...overrides,
  }
}

export function installFakePaymentsServer(
  initial: {
    settlements?: SettlementPayload[]
    ledger?: WalletLedgerPayload[]
    earnings?: DriverEarningsPayload[]
    pageSize?: number
  } = {},
) {
  const settlements = structuredClone(initial.settlements ?? [])
  const requests: { method: string; path: string; body: Record<string, string> }[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    const search = (url.searchParams.get('q') ?? '').toLowerCase()
    const matches = (...fields: string[]) =>
      !search || fields.some((field) => field.toLowerCase().includes(search))
    const method = (init?.method ?? 'GET').toUpperCase()
    const body = init?.body ? (JSON.parse(String(init.body)) as Record<string, string>) : {}
    requests.push({ method, path, body })

    if (method === 'GET' && path === '/v1/admin/settlements') {
      const items = settlements.filter((item) =>
        matches(item.reference, item.driver.name, item.passenger.name, item.plate_number),
      )
      return json({ view: 'all', items, has_more: false })
    }
    const detail = /^\/v1\/admin\/settlements\/(\d+)$/.exec(path)
    if (method === 'GET' && detail) {
      const found = settlements.find((item) => item.id === Number(detail[1]))
      return found ? json(found) : json({ message: 'This settlement was not found.' }, 404)
    }
    const resolve = /^\/v1\/admin\/settlements\/(\d+)\/resolve$/.exec(path)
    if (method === 'POST' && resolve) {
      const found = settlements.find((item) => item.id === Number(resolve[1]))
      if (!found) return json({ message: 'This settlement was not found.' }, 404)
      if (found.cash_outcome === 'paid' || found.ride_status !== 'completed') {
        return json({ message: 'Only completed trips with unconfirmed cash can be resolved.' }, 409)
      }
      found.resolution = body.resolution ?? ''
      found.resolution_note = (body.note ?? '').trim()
      found.reviewed_at = '2026-12-15T01:00:00Z'
      found.reviewer_name = 'Ops Admin'
      return new Response(null, { status: 204 })
    }
    if (method === 'GET' && path === '/v1/admin/wallet-ledger') {
      const items = (initial.ledger ?? []).filter((entry) =>
        matches(entry.driver_name, entry.reference, entry.kind),
      )
      return json({ items, has_more: false })
    }
    if (method === 'GET' && path === '/v1/admin/driver-earnings') {
      return json(
        fakeListPage(
          initial.earnings ?? [],
          url.searchParams,
          (item) => [item.name, item.phone, item.plate_number],
          initial.pageSize,
        ),
      )
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, settlements, requests }
}
