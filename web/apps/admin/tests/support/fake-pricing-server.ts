import { vi } from 'vitest'
import type { PricingPayload, PricingValuesPayload } from '@/features/pricing'

export function pricingPayload(overrides: Partial<PricingPayload['pricing']> = {}): PricingPayload {
  return {
    pricing: {
      base_fare: 2000,
      base_distance_km: 1,
      per_kilometer: 300,
      per_minute: 0,
      airport_surcharge: 400,
      fare_discount: 400,
      commission_bps: 1500,
      airport_zone: { latitude: 7.8256, longitude: 123.4596, radius_meters: 1000 },
      customized: false,
      updated_at: null,
      updated_by_name: '',
      ...overrides,
    },
    operations: {
      passenger_wait_seconds: 300,
      driver_location_max_age_seconds: 45,
      arrival_radius_meters: 150,
      bid_session_seconds: 90,
      reporting_timezone: 'Asia/Manila',
    },
  }
}

export function installFakePricingServer(initial: PricingPayload = pricingPayload()) {
  const state = { payload: structuredClone(initial), failSave: false }
  const requests: { method: string; path: string; body: Partial<PricingValuesPayload> }[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const path = new URL(String(input), 'http://localhost').pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    const body = init?.body ? (JSON.parse(String(init.body)) as Partial<PricingValuesPayload>) : {}
    requests.push({ method, path, body })
    if (path !== '/v1/admin/pricing') return json({ message: 'Offline in tests.' }, 503)
    if (method === 'GET') return json(state.payload)
    if (method === 'PUT') {
      if (state.failSave) return json({ message: 'Commission must be between 0% and 50%.' }, 422)
      state.payload = {
        ...state.payload,
        pricing: {
          ...state.payload.pricing,
          ...body,
          customized: true,
          updated_at: '2026-12-16T02:00:00Z',
          updated_by_name: 'Ops Admin',
        },
      }
      return json(state.payload)
    }
    return json({ message: 'Method not allowed.' }, 405)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, requests, state }
}
