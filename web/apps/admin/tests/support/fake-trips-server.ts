import { vi } from 'vitest'
import type { BidSessionPayload, TripDetailPayload, TripPayload } from '@/features/trips'
import type { ManagedDriverPayload } from '@/features/users'

export function tripPayload(overrides: Partial<TripPayload> = {}): TripPayload {
  return {
    id: 21,
    reference: '701629644618919',
    status: 'completed',
    fare_amount: 8550,
    ride_type: 'Solo Ride',
    pickup: { name: 'Gaisano Mall', point: { latitude: 7.8257, longitude: 123.437 } },
    dropoff: { name: 'Medical Center, Dao', point: { latitude: 7.835, longitude: 123.45 } },
    distance_km: 4.2,
    duration_minutes: 14,
    requested_at: '2026-12-15T01:00:00Z',
    completed_at: '2026-12-15T01:20:00Z',
    passenger: { id: 4, name: 'Althea Villanueva', phone: '+639358124091' },
    driver: { id: 32, name: 'Brandon Lee', phone: '+639171112233' },
    vehicle_type: 'Tricycle',
    plate_number: '6184-ND',
    cancellation: null,
    ...overrides,
  }
}

export function bidSessionPayload(overrides: Partial<BidSessionPayload> = {}): BidSessionPayload {
  return {
    id: 67,
    reference: '701697173843265',
    status: 'open',
    ride_type: 'Solo Ride',
    pickup: 'Plaza Luz',
    dropoff: 'Port Area',
    note: 'Near the blue gate',
    distance_km: 3.4,
    duration_minutes: 10,
    offered_fare: 6000,
    fare_discount: '',
    expires_at: '2099-01-01T00:00:00Z',
    created_at: '2026-12-15T02:00:00Z',
    passenger: { id: 5, name: 'Clarisse Abella', phone: '+639170000005' },
    target_driver: null,
    accepted_driver_id: 0,
    offers: [
      {
        id: 9,
        driver_id: 3,
        driver_name: 'Danilo Mendoza',
        plate_number: '4912-NC',
        vehicle_type: 'Tricycle',
        fare_amount: 6500,
        status: 'pending',
        created_at: '2026-12-15T02:00:30Z',
      },
    ],
    ...overrides,
  }
}

const ACTIVE = new Set(['requested', 'assigned', 'accepted', 'arrived', 'in_transit'])

export function installFakeTripsServer(
  initial: {
    trips?: TripPayload[]
    bidSessions?: BidSessionPayload[]
    drivers?: ManagedDriverPayload[]
    events?: TripDetailPayload['events']
  } = {},
) {
  const trips = initial.trips ?? []
  const sessions = initial.bidSessions ?? []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    const view = url.searchParams.get('view') ?? 'all'
    if (path === '/v1/admin/trips') {
      const items = trips.filter((trip) => {
        if (view === 'active') return ACTIVE.has(trip.status)
        if (view === 'cancelled') return trip.status === 'cancelled'
        return true
      })
      return json({ view, items, has_more: false })
    }
    const detail = /^\/v1\/admin\/trips\/(\d+)$/.exec(path)
    if (detail) {
      const trip = trips.find((item) => item.id === Number(detail[1]))
      return trip
        ? json({ ...trip, events: initial.events ?? [] })
        : json({ message: 'This trip was not found.' }, 404)
    }
    if (path === '/v1/admin/bid-sessions') {
      const items = view === 'open' ? sessions.filter((item) => item.status === 'open') : sessions
      return json({ view, items, has_more: false })
    }
    if (path === '/v1/admin/drivers') {
      return json({ items: initial.drivers ?? [], has_more: false })
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock }
}
