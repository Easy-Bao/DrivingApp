import { describe, expect, it } from 'vitest'
import {
  toDriverEarningsRecord,
  toSettlementRecord,
  toWalletLedgerEntry,
} from '@/features/payments'
import {
  driverEarningsPayload,
  settlementPayload,
  walletLedgerPayload,
} from '../../support/fake-payments-server'

describe('features/payments', () => {
  it('derives settlement status and the unpaid amount from live settlements', () => {
    expect(toSettlementRecord(settlementPayload())).toMatchObject({
      id: 'STL-16',
      tripId: '7016-0041',
      driverId: 'DRV-3',
      routeSummary: 'Plaza Luz → Gaisano Mall',
      state: 'needs_review',
      shortfallCentavos: 3000,
    })
    expect(
      toSettlementRecord(
        settlementPayload({ cash_received_amount: 10000, cash_change_amount: 3500 }),
      ).shortfallCentavos,
    ).toBe(1500)
    expect(
      toSettlementRecord(settlementPayload({ cash_outcome: 'paid', payment_status: 'paid' })),
    ).toMatchObject({ state: 'settled', shortfallCentavos: 0 })
    expect(
      toSettlementRecord(settlementPayload({ ride_status: 'cancelled', cash_outcome: 'unpaid' })),
    ).toMatchObject({ state: 'cancelled', shortfallCentavos: 0 })
    expect(toSettlementRecord(settlementPayload({ resolution: 'waived' })).state).toBe('waived')
    expect(toSettlementRecord(settlementPayload({ cash_outcome: 'mystery' })).cashOutcome).toBe(
      'unpaid',
    )
  })

  it('maps wallet entries and driver earnings', () => {
    expect(toWalletLedgerEntry(walletLedgerPayload())).toMatchObject({
      id: 'LED-6',
      driverId: 'DRV-3',
      kind: 'Cash Trip',
      amountCentavos: 2344,
    })
    expect(
      toDriverEarningsRecord(driverEarningsPayload({ account_status: 'suspended' })),
    ).toMatchObject({ id: 'DRV-3', suspended: true, balanceCentavos: 14596, unconfirmedTrips: 11 })
  })
})
