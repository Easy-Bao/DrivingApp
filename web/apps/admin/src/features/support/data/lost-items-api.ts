import { httpClient } from '@/core/http/http-client'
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

export interface LostItemReportPagePayload {
  items: LostItemReportPayload[]
  has_more: boolean
}

export function fetchLostItemReports(): Promise<LostItemReportPagePayload> {
  return httpClient<LostItemReportPagePayload>('/v1/admin/lost-item-reports')
}
