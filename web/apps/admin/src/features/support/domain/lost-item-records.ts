import type { LostItemReportPayload } from '@/features/support/data/lost-items-api'
import type { LostItemRecord, LostItemStatus } from '@/features/support/types'
import type { BadgeTone } from '@/shared'

export const LOST_ITEM_STATUS_LABELS: Record<LostItemStatus, string> = {
  pending: 'Waiting on driver',
  found: 'Found',
  not_found: 'Not found',
}

export function lostItemStatusTone(status: LostItemStatus): BadgeTone {
  if (status === 'found') return 'success'
  if (status === 'not_found') return 'neutral'
  return 'warning'
}

export function toLostItemRecord(payload: LostItemReportPayload): LostItemRecord {
  return {
    id: payload.id,
    tripReference: payload.reference || `Trip ${payload.ride_id}`,
    route: [payload.pickup, payload.dropoff].filter(Boolean).join(' → '),
    description: payload.description,
    status: payload.status,
    driverNote: payload.driver_note,
    reportedAt: payload.reported_at,
    respondedAt: payload.responded_at,
    riderName: payload.rider.name || `Rider ${payload.rider.id}`,
    riderPhone: payload.rider.phone,
    driverName: payload.driver.name || `Driver ${payload.driver.id}`,
    driverPhone: payload.driver.phone,
  }
}
