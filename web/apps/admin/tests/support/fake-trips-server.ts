import { vi } from 'vitest'
import type { TopUpPayload } from '@/features/credits'
import type { SettlementPayload } from '@/features/payments'
import type {
  BidSessionPayload,
  EmergencyStopPayload,
  SafetyReportPayload,
  TripDetailPayload,
  TripPayload,
} from '@/features/trips'
import type { ManagedDriverPayload } from '@/features/users'
import { fakeListPage } from './fake-list-page'

export function tripPayload(overrides: Partial<TripPayload> = {}): TripPayload {
  return {
    id: 21,
    reference: '701629644618919',
    status: 'completed',
    fare_amount: 8550,
    ride_type: 'Solo Ride',
    payment_method: 'cash',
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

export function safetyReportPayload(
  overrides: Partial<SafetyReportPayload> = {},
): SafetyReportPayload {
  return {
    id: 3,
    ride_id: 21,
    reference: '701629644618919',
    reporter_role: 'passenger',
    category: 'unsafe_driving',
    severity: 'high',
    description: 'Driver was speeding on the highway.',
    status: 'submitted',
    submitted_at: '2026-12-15T01:30:00Z',
    reporter: { id: 4, name: 'Althea Villanueva', phone: '+639358124091' },
    reported: { id: 32, name: 'Brandon Lee', phone: '+639171112233' },
    pickup: 'Gaisano Mall',
    dropoff: 'Medical Center, Dao',
    review_note: '',
    reviewed_at: null,
    reviewer_name: '',
    ...overrides,
  }
}

export function emergencyPayload(
  overrides: Partial<EmergencyStopPayload> = {},
): EmergencyStopPayload {
  return {
    id: 6,
    ride_id: 5,
    reference: '701600000000005',
    reason: 'medical_emergency',
    details: 'Rider fainted',
    from_status: 'in_transit',
    critical: true,
    triggered_at: '2026-12-15T02:10:00Z',
    triggered_by_name: 'Althea Villanueva',
    triggered_by_role: 'passenger',
    passenger: { id: 4, name: 'Althea Villanueva', phone: '+63 935 812 4091' },
    driver: { id: 32, name: 'Brandon Lee', phone: '+639171112233' },
    plate_number: '6184-ND',
    vehicle_type: 'Tricycle',
    pickup: { name: 'Gaisano Mall', point: { latitude: 7.82571, longitude: 123.43702 } },
    dropoff: { name: 'Port Area', point: null },
    resolution_summary: '',
    resolved_at: null,
    resolver_name: '',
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
    reports?: SafetyReportPayload[]
    emergencies?: EmergencyStopPayload[]
    settlements?: SettlementPayload[]
    topUps?: TopUpPayload[]
    pageSize?: number
  } = {},
) {
  const trips = structuredClone(initial.trips ?? [])
  const sessions = initial.bidSessions ?? []
  const reports = structuredClone(initial.reports ?? [])
  const emergencies = structuredClone(initial.emergencies ?? [])
  const requests: { method: string; path: string; body: Record<string, string> }[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    const view = url.searchParams.get('view') ?? 'all'
    const method = (init?.method ?? 'GET').toUpperCase()
    if (method === 'POST') {
      const body = init?.body ? (JSON.parse(String(init.body)) as Record<string, string>) : {}
      requests.push({ method, path, body })
      const review = /^\/v1\/admin\/trips\/(\d+)\/cancellation-review$/.exec(path)
      if (review) {
        const trip = trips.find((item) => item.id === Number(review[1]))
        if (!trip?.cancellation)
          return json({ message: 'Only cancelled trips can be reviewed.' }, 409)
        trip.cancellation.responsibility = body.responsibility ?? ''
        trip.cancellation.review = {
          responsibility: body.responsibility ?? '',
          note: body.note ?? '',
          reviewer_name: 'Fleet Operator',
          reviewed_at: '2026-12-15T03:00:00Z',
        }
        return new Response(null, { status: 204 })
      }
      const moderate = /^\/v1\/admin\/safety-reports\/(\d+)\/review$/.exec(path)
      if (moderate) {
        const report = reports.find((item) => item.id === Number(moderate[1]))
        if (!report) return json({ message: 'This safety report was not found.' }, 404)
        report.status = body.status ?? report.status
        report.review_note = body.note ?? ''
        report.reviewer_name = 'Fleet Operator'
        report.reviewed_at = '2026-12-15T03:00:00Z'
        return new Response(null, { status: 204 })
      }
      const resolve = /^\/v1\/admin\/emergencies\/(\d+)\/resolve$/.exec(path)
      if (resolve) {
        const stop = emergencies.find((item) => item.id === Number(resolve[1]))
        if (!stop) return json({ message: 'This emergency stop was not found.' }, 404)
        if (stop.resolved_at) {
          return json({ message: 'This emergency stop is already resolved.' }, 409)
        }
        stop.resolution_summary = body.summary ?? ''
        stop.resolver_name = 'Fleet Operator'
        stop.resolved_at = '2026-12-15T03:00:00Z'
        return new Response(null, { status: 204 })
      }
      return json({ message: 'Offline in tests.' }, 503)
    }
    if (path === '/v1/admin/safety-reports') {
      return json(
        fakeListPage(
          reports,
          url.searchParams,
          (item) => [item.reference, item.reporter.name, item.reported.name, item.description],
          initial.pageSize,
        ),
      )
    }
    if (path === '/v1/admin/emergencies') {
      return json(
        fakeListPage(
          emergencies,
          url.searchParams,
          (item) => [item.reference, item.passenger.name, item.driver.name, item.plate_number],
          initial.pageSize,
        ),
      )
    }
    if (path === '/v1/admin/trips') {
      const search = (url.searchParams.get('q') ?? '').toLowerCase()
      const items = trips.filter((trip) => {
        if (view === 'active' && !ACTIVE.has(trip.status)) return false
        if (view === 'cancelled' && trip.status !== 'cancelled') return false
        if (
          view === 'pending_review' &&
          (trip.status !== 'cancelled' || trip.cancellation?.responsibility !== 'pending_review')
        ) {
          return false
        }
        if (!search) return true
        return [
          trip.reference,
          trip.passenger.name,
          trip.passenger.phone,
          trip.driver?.name ?? '',
        ].some((field) => field.toLowerCase().includes(search))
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
      const page = fakeListPage(
        items,
        url.searchParams,
        (item) => [item.reference, item.passenger.name, item.pickup, item.dropoff],
        initial.pageSize,
      )
      return json({ view, ...page })
    }
    if (path === '/v1/admin/drivers') {
      return json({ items: initial.drivers ?? [], has_more: false })
    }
    if (path === '/v1/admin/settlements') {
      return json({ view: 'all', items: initial.settlements ?? [], has_more: false })
    }
    if (path === '/v1/admin/credits/top-ups') {
      return json({ items: initial.topUps ?? [], has_more: false, next_cursor: '' })
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, trips, reports, emergencies, requests }
}
