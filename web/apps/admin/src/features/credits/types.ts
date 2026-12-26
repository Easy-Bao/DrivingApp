export type TopUpStatus = 'pending' | 'approved' | 'rejected'

export interface TopUpRecord {
  id: number
  reference: string
  amount: number
  priceCentavos: number
  commissionCentavos: number
  payerReference: string
  status: TopUpStatus
  rejectionReason: string
  reviewedAt: string | null
  createdAt: string
  driverId: number
  driverName: string
  driverPhone: string
  driverBalance: number
  reviewerName: string
}

export interface PaymentDetailsRecord {
  bankName: string
  accountName: string
  accountNumber: string
  updatedAt: string
  updatedByName: string
}

export type CreditEntryKind =
  | 'welcome'
  | 'booking_fee'
  | 'top_up'
  | 'cancellation_penalty'
  | 'booking_fee_refund'
  | 'cancellation_penalty_refund'

export interface CreditEntryRecord {
  id: number
  label: string
  reference: string
  amount: number
  balanceAfter: number
  createdAt: string
}
