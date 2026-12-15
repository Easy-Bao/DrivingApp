import { beforeEach, describe, expect, it } from 'vitest'
import { resetSettingsForTesting, useAuditLogs, usePlatformConfig } from '@/features/settings'
import {
  buildQrSvg,
  resetPaymentsForTesting,
  toDriverEarningsRecord,
  toSettlementRecord,
  toWalletLedgerEntry,
  useFarePricing,
  validateQrUploadFile,
} from '@/features/payments'
import {
  driverEarningsPayload,
  settlementPayload,
  walletLedgerPayload,
} from '../../support/fake-payments-server'

describe('features/payments', () => {
  beforeEach(() => {
    resetSettingsForTesting()
    resetPaymentsForTesting()
  })

  it('escapes XML special characters inside QR codes', () => {
    const decodedQr = decodeURIComponent(buildQrSvg('QR<test>&1', '#171717'))
    expect(decodedQr).not.toContain('<test>')
    expect(decodedQr).toContain('QR&lt;test&gt;&amp;1')
  })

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

  it('persists validated tariff configuration rules with audit logs and validates QR uploads', () => {
    const { rules, saveFareRule } = useFarePricing()
    const { config } = usePlatformConfig()
    const { logs } = useAuditLogs()

    const standard = rules.value[0]!
    expect(standard.baseFareCentavos).toBe(config.value.baseFareCentavos)

    const invalid = saveFareRule({ ...standard, baseFareCentavos: 0 })
    expect(invalid.ok).toBe(false)

    const saved = saveFareRule({ ...standard, baseFareCentavos: 3000 })
    expect(saved.ok).toBe(true)
    expect(rules.value[0]?.baseFareCentavos).toBe(3000)
    expect(logs.value[0]?.action).toBe('TARIFF_MATRIX_UPDATED')

    expect(validateQrUploadFile({ name: 'qr.png', type: 'image/png', size: 1024 })).toBeNull()
    expect(
      validateQrUploadFile({ name: 'payload.exe', type: 'application/x-msdownload', size: 1024 }),
    ).toBeTruthy()
    expect(
      validateQrUploadFile({ name: 'huge.png', type: 'image/png', size: 5 * 1024 * 1024 }),
    ).toBeTruthy()
  })
})
