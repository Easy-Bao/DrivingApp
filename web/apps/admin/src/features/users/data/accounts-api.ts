import { httpClient } from '@/core/http/http-client'

interface StandingPayload {
  account_status: string
  suspension_reason: string
  suspended_at: string | null
}

export interface ManagedDriverPayload extends StandingPayload {
  id: number
  name: string
  email: string
  phone: string
  verified: boolean
  joined_at: string
  vehicle_type: string
  plate_number: string
  rating: number
  rating_count: number
  online: boolean
  wallet_balance: number
  completed_trips: number
}

export interface ManagedRiderPayload extends StandingPayload {
  id: number
  name: string
  email: string
  phone: string
  joined_at: string
  completed_trips: number
  cancelled_trips: number
  spend_amount: number
  rating: number
  rating_count: number
}

export interface AccountListPayload<T> {
  items: T[]
  has_more: boolean
}

export interface OperatorPayload extends StandingPayload {
  id: number
  name: string
  email: string
  phone: string
  joined_at: string
  last_active_at: string | null
  action_count: number
  is_you: boolean
}

export type ManagedAccountKind = 'drivers' | 'riders' | 'operators'

export function fetchDrivers(): Promise<AccountListPayload<ManagedDriverPayload>> {
  return httpClient<AccountListPayload<ManagedDriverPayload>>('/v1/admin/drivers')
}

export function fetchRiders(): Promise<AccountListPayload<ManagedRiderPayload>> {
  return httpClient<AccountListPayload<ManagedRiderPayload>>('/v1/admin/riders')
}

export function fetchOperators(): Promise<AccountListPayload<OperatorPayload>> {
  return httpClient<AccountListPayload<OperatorPayload>>('/v1/admin/operators')
}

export function suspendAccount(
  kind: ManagedAccountKind,
  id: number,
  reason: string,
): Promise<void> {
  return httpClient<void>(`/v1/admin/${kind}/${id}/suspend`, {
    method: 'POST',
    body: JSON.stringify({ reason }),
  })
}

export function reactivateAccount(kind: ManagedAccountKind, id: number): Promise<void> {
  return httpClient<void>(`/v1/admin/${kind}/${id}/reactivate`, { method: 'POST' })
}
