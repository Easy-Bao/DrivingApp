import type { CreditEntryPayload } from '@/features/credits/data/credits-api'
import type { CreditEntryKind, CreditEntryRecord } from '@/features/credits/types'

// Same wording as the driver app's credit history, so operators and drivers name entries alike.
const CREDIT_ENTRY_LABELS: Record<CreditEntryKind, string> = {
  welcome: 'Welcome credits',
  booking_fee: 'Booking',
  top_up: 'Top up',
  cancellation_penalty: 'Cancellation penalty',
  booking_fee_refund: 'Booking fee refund',
  cancellation_penalty_refund: 'Penalty refund',
}

function creditEntryLabel(kind: string): string {
  return CREDIT_ENTRY_LABELS[kind as CreditEntryKind] ?? 'Adjustment'
}

export function formatCreditChange(amount: number): string {
  const sign = amount > 0 ? '+' : amount < 0 ? '−' : ''
  return `${sign}${Math.abs(amount).toLocaleString('en-PH')}`
}

export function toCreditEntryRecord(payload: CreditEntryPayload): CreditEntryRecord {
  return {
    id: payload.id,
    label: creditEntryLabel(payload.kind),
    reference: payload.booking_reference
      ? `Trip ${payload.booking_reference}`
      : (payload.top_up_reference ?? ''),
    amount: payload.amount,
    balanceAfter: payload.balance_after,
    createdAt: payload.created_at,
  }
}
