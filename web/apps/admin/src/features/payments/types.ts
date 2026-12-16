export type CashOutcome = 'paid' | 'partial' | 'refused' | 'unpaid' | 'disputed'
export type SettlementState = 'settled' | 'needs_review' | 'reconciled' | 'waived' | 'cancelled'
export type SettlementResolution = 'reconciled' | 'waived'

export interface SettlementRecord {
  id: string
  settlementId: number
  rideId: number
  tripId: string
  driverId: string
  driverName: string
  driverPhone: string
  plateNumber: string
  passengerName: string
  passengerPhone: string
  routeSummary: string
  grossFareCentavos: number
  commissionBps: number
  commissionCentavos: number
  driverPayoutCentavos: number
  cashReceivedCentavos: number
  cashChangeCentavos: number
  shortfallCentavos: number
  cashOutcome: CashOutcome
  state: SettlementState
  recordedAt: string
  completedAt: string
  settledAt: string
  resolutionNote: string
  reviewedAt: string
  reviewerName: string
}

export interface WalletLedgerEntry {
  id: string
  driverId: string
  driverName: string
  tripId: string
  rideId: number
  kind: string
  amountCentavos: number
  commissionCentavos: number
  createdAt: string
}

export interface DriverEarningsRecord {
  id: string
  userId: number
  name: string
  phone: string
  plateNumber: string
  suspended: boolean
  balanceCentavos: number
  balanceUpdatedAt: string
  completedTrips: number
  paidTrips: number
  grossPaidCentavos: number
  commissionPaidCentavos: number
  payoutPaidCentavos: number
  unconfirmedTrips: number
  unconfirmedCentavos: number
  lastTripAt: string
}

export interface PaymentActionResult {
  ok: boolean
  error?: string
}
