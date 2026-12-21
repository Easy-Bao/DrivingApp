import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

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

export function fetchDrivers(
  request: ListPageRequest = {},
): Promise<ListPagePayload<ManagedDriverPayload>> {
  return httpClient<ListPagePayload<ManagedDriverPayload>>(
    withListQuery('/v1/admin/drivers', request),
  )
}

export function fetchRiders(
  request: ListPageRequest = {},
): Promise<ListPagePayload<ManagedRiderPayload>> {
  return httpClient<ListPagePayload<ManagedRiderPayload>>(
    withListQuery('/v1/admin/riders', request),
  )
}

export function fetchOperators(): Promise<AccountListPayload<OperatorPayload>> {
  return httpClient<AccountListPayload<OperatorPayload>>('/v1/admin/operators')
}

export interface NewOperatorPayload {
  email: string
  name: string
  phone: string
  password: string
}

export interface CreatedOperatorPayload {
  id: number
  email: string
  name: string
}

export function createOperator(payload: NewOperatorPayload): Promise<CreatedOperatorPayload> {
  return httpClient<CreatedOperatorPayload>('/v1/admin/operators', {
    method: 'POST',
    body: JSON.stringify(payload),
  })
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
