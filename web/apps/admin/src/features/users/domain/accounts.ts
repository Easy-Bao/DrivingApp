import type {
  ManagedDriverPayload,
  ManagedRiderPayload,
  OperatorPayload,
} from '@/features/users/data/accounts-api'
import type {
  DriverRecord,
  DriverStatus,
  OperatorRecord,
  RiderRecord,
} from '@/features/users/types'

function driverStatus(payload: ManagedDriverPayload): DriverStatus {
  if (payload.account_status === 'suspended') return 'Suspended'
  if (!payload.verified) return 'Unverified'
  return 'Active'
}

export function toDriverRecord(payload: ManagedDriverPayload): DriverRecord {
  return {
    id: `DRV-${payload.id}`,
    driverId: payload.id,
    name: payload.name || payload.email,
    email: payload.email,
    phone: payload.phone,
    vehicle: payload.vehicle_type,
    plate: payload.plate_number,
    trips: payload.completed_trips,
    rating: payload.rating,
    ratingCount: payload.rating_count,
    walletBalanceCentavos: payload.wallet_balance,
    online: payload.online,
    verified: payload.verified,
    status: driverStatus(payload),
    suspensionReason: payload.suspension_reason,
    suspendedAt: payload.suspended_at,
    joinedAt: payload.joined_at,
  }
}

export function toRiderRecord(payload: ManagedRiderPayload): RiderRecord {
  return {
    id: `RDR-${payload.id}`,
    riderId: payload.id,
    name: payload.name || payload.email,
    email: payload.email,
    phone: payload.phone,
    totalTrips: payload.completed_trips,
    cancelledTrips: payload.cancelled_trips,
    lifetimeSpendCentavos: payload.spend_amount,
    rating: payload.rating,
    ratingCount: payload.rating_count,
    standing: payload.account_status === 'suspended' ? 'Suspended' : 'Active',
    suspensionReason: payload.suspension_reason,
    suspendedAt: payload.suspended_at,
    joinedAt: payload.joined_at,
  }
}

export function toOperatorRecord(payload: OperatorPayload): OperatorRecord {
  return {
    id: `OPR-${payload.id}`,
    operatorId: payload.id,
    name: payload.name || payload.email,
    email: payload.email,
    phone: payload.phone,
    standing: payload.account_status === 'suspended' ? 'Suspended' : 'Active',
    suspensionReason: payload.suspension_reason,
    suspendedAt: payload.suspended_at,
    joinedAt: payload.joined_at,
    lastActiveAt: payload.last_active_at ?? '',
    actionCount: payload.action_count,
    isYou: payload.is_you,
  }
}
