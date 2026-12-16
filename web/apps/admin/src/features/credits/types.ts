export type TopUpStatus = 'pending' | 'approved' | 'rejected'

export interface TopUpRecord {
  id: number
  reference: string
  amount: number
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
