import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'
import type { LostItemStatus } from '@/features/support/types'

interface LostItemPartyPayload {
  id: number
  name: string
  phone: string
}

export interface LostItemReportPayload {
  id: number
  ride_id: number
  reference: string
  description: string
  status: LostItemStatus
  driver_note: string
  reported_at: string
  responded_at: string | null
  rider: LostItemPartyPayload
  driver: LostItemPartyPayload
  pickup: string
  dropoff: string
}

export function fetchLostItemReports(
  request: ListPageRequest = {},
): Promise<ListPagePayload<LostItemReportPayload>> {
  return httpClient<ListPagePayload<LostItemReportPayload>>(
    withListQuery('/v1/admin/lost-item-reports', request),
  )
}
