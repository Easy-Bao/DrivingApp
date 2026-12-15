import { httpClient } from '@/core/http/http-client'
import type { DashboardTimeframe } from '@/features/dashboard/types'

export interface OverviewTotalsPayload {
  trips: number
  completed: number
  cancelled: number
  dispatching: number
  in_progress: number
  revenue_amount: number
  active_drivers: number
  targeted_bookings: number
}

export interface OverviewBucketPayload {
  label: string
  started_at: string
  trips: number
  revenue_amount: number
}

export interface OverviewPayload {
  range: DashboardTimeframe
  generated_at: string
  current: OverviewTotalsPayload
  previous: OverviewTotalsPayload
  buckets: OverviewBucketPayload[]
  live: {
    active_rides: number
    online_drivers: number
  }
}

export function fetchOverview(timeframe: DashboardTimeframe): Promise<OverviewPayload> {
  return httpClient<OverviewPayload>(`/v1/admin/overview?range=${encodeURIComponent(timeframe)}`)
}
