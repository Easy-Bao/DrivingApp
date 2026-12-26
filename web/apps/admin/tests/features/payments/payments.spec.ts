import { describe, expect, it } from 'vitest'
import { toDriverEarningsRecord } from '@/features/payments'
import { driverEarningsPayload } from '../../support/fake-payments-server'

describe('features/payments', () => {
  it('maps driver earnings to trips and full fares', () => {
    expect(
      toDriverEarningsRecord(driverEarningsPayload({ account_status: 'suspended' })),
    ).toMatchObject({ id: 'DRV-3', suspended: true, completedTrips: 17, faresCentavos: 49500 })
  })
})
