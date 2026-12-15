import type {
  DriverEarningsPayload,
  SettlementPayload,
  WalletLedgerPayload,
} from '@/features/payments/data/payments-api'
import type {
  CashOutcome,
  DriverEarningsRecord,
  SettlementRecord,
  SettlementState,
  WalletLedgerEntry,
} from '@/features/payments/types'

const CASH_OUTCOMES: readonly CashOutcome[] = ['paid', 'partial', 'refused', 'unpaid', 'disputed']

export const CASH_OUTCOME_LABELS: Record<CashOutcome, string> = {
  paid: 'Paid',
  partial: 'Partly Paid',
  refused: 'Refused',
  unpaid: 'Not Confirmed',
  disputed: 'Disputed',
}

export const SETTLEMENT_STATE_LABELS: Record<SettlementState, string> = {
  settled: 'Settled',
  needs_review: 'Needs Review',
  reconciled: 'Reconciled',
  waived: 'Waived',
  cancelled: 'Cancelled Trip',
}

const LEDGER_KIND_LABELS: Record<string, string> = {
  cash_trip: 'Cash Trip',
}

function cashOutcome(raw: string): CashOutcome {
  return (CASH_OUTCOMES as readonly string[]).includes(raw) ? (raw as CashOutcome) : 'unpaid'
}

function settlementState(payload: SettlementPayload, outcome: CashOutcome): SettlementState {
  if (payload.ride_status !== 'completed') return 'cancelled'
  if (outcome === 'paid') return 'settled'
  if (payload.resolution === 'reconciled' || payload.resolution === 'waived') {
    return payload.resolution
  }
  return 'needs_review'
}

function routeSummary(pickup: string, dropoff: string): string {
  if (pickup && dropoff) return `${pickup} → ${dropoff}`
  return pickup || dropoff
}

export function toSettlementRecord(payload: SettlementPayload): SettlementRecord {
  const outcome = cashOutcome(payload.cash_outcome)
  const state = settlementState(payload, outcome)
  const collected = Math.max(0, payload.cash_received_amount - payload.cash_change_amount)
  const shortfall =
    state === 'cancelled' || outcome === 'paid' ? 0 : Math.max(0, payload.gross_fare - collected)
  return {
    id: `STL-${payload.id}`,
    settlementId: payload.id,
    rideId: payload.ride_id,
    tripId: payload.reference,
    driverId: payload.driver.id ? `DRV-${payload.driver.id}` : '',
    driverName: payload.driver.name || 'Unassigned',
    driverPhone: payload.driver.phone,
    plateNumber: payload.plate_number,
    passengerName: payload.passenger.name || 'Rider',
    passengerPhone: payload.passenger.phone,
    routeSummary: routeSummary(payload.pickup, payload.dropoff),
    grossFareCentavos: payload.gross_fare,
    commissionBps: payload.commission_bps,
    commissionCentavos: payload.commission_amount,
    driverPayoutCentavos: payload.driver_payout_amount,
    cashReceivedCentavos: payload.cash_received_amount,
    cashChangeCentavos: payload.cash_change_amount,
    shortfallCentavos: shortfall,
    cashOutcome: outcome,
    state,
    recordedAt: payload.created_at,
    completedAt: payload.completed_at ?? '',
    settledAt: payload.settled_at ?? '',
    resolutionNote: payload.resolution_note,
    reviewedAt: payload.reviewed_at ?? '',
    reviewerName: payload.reviewer_name,
  }
}

export function toWalletLedgerEntry(payload: WalletLedgerPayload): WalletLedgerEntry {
  return {
    id: `LED-${payload.id}`,
    driverId: `DRV-${payload.driver_id}`,
    driverName: payload.driver_name || 'Driver',
    tripId: payload.reference,
    rideId: payload.ride_id,
    kind: LEDGER_KIND_LABELS[payload.kind] ?? payload.kind.replace(/_/g, ' '),
    amountCentavos: payload.amount,
    commissionCentavos: payload.commission_amount,
    createdAt: payload.created_at,
  }
}

export function toDriverEarningsRecord(payload: DriverEarningsPayload): DriverEarningsRecord {
  return {
    id: `DRV-${payload.driver_id}`,
    userId: payload.driver_id,
    name: payload.name || 'Driver',
    phone: payload.phone,
    plateNumber: payload.plate_number,
    suspended: payload.account_status === 'suspended',
    balanceCentavos: payload.balance,
    balanceUpdatedAt: payload.balance_updated_at ?? '',
    completedTrips: payload.completed_trips,
    paidTrips: payload.paid_trips,
    grossPaidCentavos: payload.gross_paid,
    commissionPaidCentavos: payload.commission_paid,
    payoutPaidCentavos: payload.payout_paid,
    unconfirmedTrips: payload.unconfirmed_trips,
    unconfirmedCentavos: payload.unconfirmed_amount,
    lastTripAt: payload.last_trip_at ?? '',
  }
}
