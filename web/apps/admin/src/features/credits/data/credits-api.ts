import { httpClient, httpRequest } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

export type TopUpStatusPayload = 'pending' | 'approved' | 'rejected'
export type TopUpStatusFilter = TopUpStatusPayload | 'all'

export interface TopUpPayload {
  id: number
  reference: string
  amount: number
  payment_method: string
  payer_reference: string
  status: TopUpStatusPayload
  rejection_reason: string
  reviewed_at: string | null
  created_at: string
  driver: { id: number; name: string; phone: string; balance: number }
  reviewer_name: string
}

export interface PaymentDetailsPayload {
  bank_name: string
  account_name: string
  account_number: string
  updated_at: string
  updated_by_name: string
}

const TOP_UPS_PATH = '/v1/admin/credits/top-ups'
const PAYMENT_DETAILS_PATH = '/v1/admin/credits/payment-details'

export function fetchTopUps(
  status: TopUpStatusFilter,
  request: ListPageRequest = {},
): Promise<ListPagePayload<TopUpPayload>> {
  return httpClient<ListPagePayload<TopUpPayload>>(withListQuery(TOP_UPS_PATH, request, { status }))
}

export function approveTopUp(id: number): Promise<TopUpPayload> {
  return httpClient<TopUpPayload>(`${TOP_UPS_PATH}/${id}/approve`, { method: 'POST' })
}

export function rejectTopUp(id: number, reason: string): Promise<TopUpPayload> {
  return httpClient<TopUpPayload>(`${TOP_UPS_PATH}/${id}/reject`, {
    method: 'POST',
    body: JSON.stringify({ reason }),
  })
}

async function fetchImage(path: string, failure: string): Promise<Blob> {
  const response = await httpRequest(path, { headers: { Accept: 'image/*' } })
  if (!response.ok) throw new Error(failure)
  return response.blob()
}

export function fetchTopUpProof(id: number): Promise<Blob> {
  return fetchImage(`${TOP_UPS_PATH}/${id}/proof`, 'Unable to open this screenshot.')
}

export function fetchPaymentDetails(): Promise<PaymentDetailsPayload> {
  return httpClient<PaymentDetailsPayload>(PAYMENT_DETAILS_PATH)
}

export function fetchPaymentQRCode(): Promise<Blob> {
  return fetchImage(`${PAYMENT_DETAILS_PATH}/qr`, 'Unable to open the QR code.')
}

export interface PaymentDetailsInput {
  bankName: string
  accountName: string
  accountNumber: string
  qrCode: File | null
}

export function savePaymentDetails(input: PaymentDetailsInput): Promise<PaymentDetailsPayload> {
  const form = new FormData()
  form.set('bank_name', input.bankName)
  form.set('account_name', input.accountName)
  form.set('account_number', input.accountNumber)
  if (input.qrCode) form.set('qr_code', input.qrCode, input.qrCode.name || 'payment-qr')
  return httpClient<PaymentDetailsPayload>(PAYMENT_DETAILS_PATH, { method: 'PUT', body: form })
}

export interface DriverCreditSummaryPayload {
  balance: number
  booking_fee: number
  can_take_bookings: boolean
}

export interface CreditEntryPayload {
  id: number
  kind: string
  amount: number
  balance_after: number
  ride_id?: number
  booking_reference?: string
  top_up_id?: number
  top_up_reference?: string
  created_at: string
}

export interface CreditEntryPagePayload {
  items: CreditEntryPayload[]
  next_before: number | null
}

const DRIVER_CREDITS_PATH = '/v1/admin/credits/drivers'

export function fetchDriverCreditSummary(driverId: number): Promise<DriverCreditSummaryPayload> {
  return httpClient<DriverCreditSummaryPayload>(`${DRIVER_CREDITS_PATH}/${driverId}`)
}

export function fetchDriverCreditEntries(
  driverId: number,
  before?: number,
): Promise<CreditEntryPagePayload> {
  const query = before ? `?before=${before}` : ''
  return httpClient<CreditEntryPagePayload>(`${DRIVER_CREDITS_PATH}/${driverId}/entries${query}`)
}
