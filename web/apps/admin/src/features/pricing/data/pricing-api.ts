import { httpClient } from '@/core/http/http-client'

export interface PricingValuesPayload {
  base_fare: number
  base_distance_km: number
  per_kilometer: number
  per_minute: number
  airport_surcharge: number
  fare_discount: number
  commission_bps: number
}

export interface PricingPayload {
  pricing: PricingValuesPayload & {
    airport_zone: { latitude: number; longitude: number; radius_meters: number }
    customized: boolean
    updated_at: string | null
    updated_by_name: string
  }
  operations: {
    passenger_wait_seconds: number
    driver_location_max_age_seconds: number
    arrival_radius_meters: number
    bid_session_seconds: number
    reporting_timezone: string
  }
}

export function fetchPricing(): Promise<PricingPayload> {
  return httpClient<PricingPayload>('/v1/admin/pricing')
}

export function savePricing(values: PricingValuesPayload): Promise<PricingPayload> {
  return httpClient<PricingPayload>('/v1/admin/pricing', {
    method: 'PUT',
    body: JSON.stringify(values),
  })
}
