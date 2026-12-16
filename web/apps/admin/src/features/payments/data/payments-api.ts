import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

export interface PaymentPartyPayload {
  id: number
  name: string
  phone: string
}

export interface SettlementPayload {
  id: number
  ride_id: number
  reference: string
  ride_status: string
  gross_fare: number
  commission_bps: number
  commission_amount: number
  driver_payout_amount: number
  payment_status: string
  cash_outcome: string
  cash_received_amount: number
  cash_change_amount: number
  settled_at: string | null
  created_at: string
  completed_at: string | null
  driver: PaymentPartyPayload
  plate_number: string
  passenger: PaymentPartyPayload
  pickup: string
  dropoff: string
  resolution: string
  resolution_note: string
  reviewed_at: string | null
  reviewer_name: string
}

export interface WalletLedgerPayload {
  id: number
  driver_id: number
  driver_name: string
  ride_id: number
  reference: string
  amount: number
  commission_amount: number
  kind: string
  created_at: string
}

export interface DriverEarningsPayload {
  driver_id: number
  name: string
  phone: string
  plate_number: string
  account_status: string
  balance: number
  balance_updated_at: string | null
  completed_trips: number
  paid_trips: number
  gross_paid: number
  commission_paid: number
  payout_paid: number
  unconfirmed_trips: number
  unconfirmed_amount: number
  last_trip_at: string | null
}

export interface PaymentListPayload<T> {
  items: T[]
  has_more: boolean
}

export function fetchSettlements(
  request: ListPageRequest = {},
): Promise<ListPagePayload<SettlementPayload>> {
  return httpClient<ListPagePayload<SettlementPayload>>(
    withListQuery('/v1/admin/settlements', request, { view: 'all' }),
  )
}

export function fetchSettlement(settlementId: number): Promise<SettlementPayload> {
  return httpClient<SettlementPayload>(`/v1/admin/settlements/${settlementId}`)
}

export function submitSettlementResolution(
  settlementId: number,
  resolution: string,
  note: string,
): Promise<void> {
  return httpClient<void>(`/v1/admin/settlements/${settlementId}/resolve`, {
    method: 'POST',
    body: JSON.stringify({ resolution, note }),
  })
}

export function fetchWalletLedger(
  request: ListPageRequest = {},
): Promise<ListPagePayload<WalletLedgerPayload>> {
  return httpClient<ListPagePayload<WalletLedgerPayload>>(
    withListQuery('/v1/admin/wallet-ledger', request),
  )
}

export function fetchDriverEarnings(): Promise<PaymentListPayload<DriverEarningsPayload>> {
  return httpClient<PaymentListPayload<DriverEarningsPayload>>('/v1/admin/driver-earnings')
}
