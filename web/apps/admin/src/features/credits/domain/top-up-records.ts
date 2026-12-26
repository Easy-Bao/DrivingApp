import type { PaymentDetailsPayload, TopUpPayload } from '@/features/credits/data/credits-api'
import type { PaymentDetailsRecord, TopUpRecord, TopUpStatus } from '@/features/credits/types'
import type { BadgeTone } from '@/shared'

export const TOP_UP_STATUS_LABELS: Record<TopUpStatus, string> = {
  pending: 'Pending Review',
  approved: 'Approved',
  rejected: 'Rejected',
}

export const TOP_UP_REJECTION_GROUNDS = [
  { label: 'Payment not received', value: 'Payment not received' },
  { label: 'Amount does not match', value: 'Amount does not match' },
  { label: 'Screenshot is unclear', value: 'Screenshot is unclear' },
  { label: 'Duplicate request', value: 'Duplicate request' },
]

export function topUpStatusTone(status: TopUpStatus): BadgeTone {
  if (status === 'approved') return 'success'
  if (status === 'rejected') return 'danger'
  return 'warning'
}

export function formatCredits(amount: number): string {
  return `${amount.toLocaleString('en-PH')} credits`
}

export function isReviewedTopUp(record: Pick<TopUpRecord, 'status'>): boolean {
  return record.status === 'approved' || record.status === 'rejected'
}

export function topUpHistoryPathForDriver(driver: { phone?: string; name?: string }): string {
  const query = driver.phone?.trim() || driver.name?.trim() || ''
  return query
    ? `/payments/top-up-history?q=${encodeURIComponent(query)}`
    : '/payments/top-up-history'
}

export function toTopUpRecord(payload: TopUpPayload): TopUpRecord {
  return {
    id: payload.id,
    reference: payload.reference,
    amount: payload.amount,
    priceCentavos: payload.price_amount,
    commissionCentavos: payload.commission_amount,
    payerReference: payload.payer_reference,
    status: payload.status,
    rejectionReason: payload.rejection_reason,
    reviewedAt: payload.reviewed_at,
    createdAt: payload.created_at,
    driverId: payload.driver.id,
    driverName: payload.driver.name || `Driver ${payload.driver.id}`,
    driverPhone: payload.driver.phone,
    driverBalance: payload.driver.balance,
    reviewerName: payload.reviewer_name,
  }
}

export function toPaymentDetailsRecord(payload: PaymentDetailsPayload): PaymentDetailsRecord {
  return {
    bankName: payload.bank_name,
    accountName: payload.account_name,
    accountNumber: payload.account_number,
    updatedAt: payload.updated_at,
    updatedByName: payload.updated_by_name,
  }
}
