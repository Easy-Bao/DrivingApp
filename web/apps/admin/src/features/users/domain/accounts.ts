import {
  MAX_NAME_LENGTH,
  MAX_PASSWORD_BYTES,
  MIN_PASSWORD_LENGTH,
  normalizeAccountName,
} from '@/features/account'
import type {
  ManagedDriverPayload,
  ManagedRiderPayload,
  NewOperatorPayload,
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

// Mirrors the server's admin account rules so the form can explain mistakes before sending.
const INTERNATIONAL_PHONE = /^\+[1-9][0-9]{7,14}$/
const LOCAL_PHILIPPINE_PHONE = /^0(9[0-9]{9})$/
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/

export function toInternationalPhone(raw: string): string {
  const phone = raw.replace(/[\s()-]/g, '')
  const local = LOCAL_PHILIPPINE_PHONE.exec(phone)
  return local ? `+63${local[1]}` : phone
}

export function toNewOperatorPayload(
  input: NewOperatorPayload,
): { ok: true; payload: NewOperatorPayload } | { ok: false; error: string } {
  const name = normalizeAccountName(input.name)
  const email = input.email.trim().toLowerCase()
  const phone = toInternationalPhone(input.phone)
  if (!name) return { ok: false, error: 'Enter their name.' }
  if ([...name].length > MAX_NAME_LENGTH) {
    return { ok: false, error: `Keep the name under ${MAX_NAME_LENGTH} characters.` }
  }
  if (!EMAIL.test(email)) return { ok: false, error: 'Enter a valid email address.' }
  if (!INTERNATIONAL_PHONE.test(phone)) {
    return { ok: false, error: 'Enter a phone number such as 09171234567 or +639171234567.' }
  }
  if (input.password.length < MIN_PASSWORD_LENGTH) {
    return { ok: false, error: `Use a password of at least ${MIN_PASSWORD_LENGTH} characters.` }
  }
  if (new TextEncoder().encode(input.password).length > MAX_PASSWORD_BYTES) {
    return { ok: false, error: 'Use a shorter password.' }
  }
  return { ok: true, payload: { name, email, phone, password: input.password } }
}
