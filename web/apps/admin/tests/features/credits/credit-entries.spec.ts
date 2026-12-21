import { describe, expect, it } from 'vitest'
import { formatCreditChange, toCreditEntryRecord } from '@/features/credits/domain/credit-entries'

describe('features/credits credit entries', () => {
  const entry = { id: 1, amount: -5, balance_after: 95, created_at: '2026-12-16T03:00:00Z' }

  it('names each entry the way the driver app does', () => {
    expect(
      toCreditEntryRecord({
        ...entry,
        kind: 'booking_fee',
        ride_id: 12,
        booking_reference: '7016',
      }),
    ).toMatchObject({ label: 'Booking', reference: 'Trip 7016', amount: -5, balanceAfter: 95 })
    expect(
      toCreditEntryRecord({
        ...entry,
        kind: 'top_up',
        amount: 200,
        top_up_reference: 'TU-ABCD2345',
      }),
    ).toMatchObject({ label: 'Top up', reference: 'TU-ABCD2345' })
    expect(toCreditEntryRecord({ ...entry, kind: 'welcome' })).toMatchObject({
      label: 'Welcome credits',
      reference: '',
    })
    expect(toCreditEntryRecord({ ...entry, kind: 'cancellation_penalty_refund' }).label).toBe(
      'Penalty refund',
    )
    expect(toCreditEntryRecord({ ...entry, kind: 'something_new' }).label).toBe('Adjustment')
  })

  it('shows the sign of each change', () => {
    expect(formatCreditChange(1200)).toBe('+1,200')
    expect(formatCreditChange(-5)).toBe('−5')
    expect(formatCreditChange(0)).toBe('0')
  })
})
