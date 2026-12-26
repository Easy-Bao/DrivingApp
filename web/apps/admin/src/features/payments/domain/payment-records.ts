import type { DriverEarningsPayload } from '@/features/payments/data/payments-api'
import type { DriverEarningsRecord } from '@/features/payments/types'

export function toDriverEarningsRecord(payload: DriverEarningsPayload): DriverEarningsRecord {
  return {
    id: `DRV-${payload.driver_id}`,
    userId: payload.driver_id,
    name: payload.name || 'Driver',
    phone: payload.phone,
    plateNumber: payload.plate_number,
    suspended: payload.account_status === 'suspended',
    completedTrips: payload.completed_trips,
    faresCentavos: payload.fares_amount,
    lastTripAt: payload.last_trip_at ?? '',
  }
}
