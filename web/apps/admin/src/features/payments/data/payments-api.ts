import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

export interface DriverEarningsPayload {
  driver_id: number
  name: string
  phone: string
  plate_number: string
  account_status: string
  completed_trips: number
  fares_amount: number
  last_trip_at: string | null
}

export function fetchDriverEarnings(
  request: ListPageRequest = {},
): Promise<ListPagePayload<DriverEarningsPayload>> {
  return httpClient<ListPagePayload<DriverEarningsPayload>>(
    withListQuery('/v1/admin/driver-earnings', request),
  )
}
