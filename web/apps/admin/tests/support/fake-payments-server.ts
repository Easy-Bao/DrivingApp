import { vi } from 'vitest'
import type { DriverEarningsPayload } from '@/features/payments'
import { fakeListPage } from './fake-list-page'

export function driverEarningsPayload(
  overrides: Partial<DriverEarningsPayload> = {},
): DriverEarningsPayload {
  return {
    driver_id: 3,
    name: 'Brandon Lee',
    phone: '+639171112233',
    plate_number: '6184-ND',
    account_status: 'active',
    completed_trips: 17,
    fares_amount: 49500,
    last_trip_at: '2026-12-14T09:10:00Z',
    ...overrides,
  }
}

export function installFakePaymentsServer(
  initial: { earnings?: DriverEarningsPayload[]; pageSize?: number } = {},
) {
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
    const url = new URL(String(input), 'http://localhost')
    if (url.pathname.replace(/^\/api/, '') !== '/v1/admin/driver-earnings') {
      return json({ message: 'Offline in tests.' }, 503)
    }
    return json(
      fakeListPage(
        initial.earnings ?? [],
        url.searchParams,
        (item) => [item.name, item.phone, item.plate_number],
        initial.pageSize,
      ),
    )
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock }
}
