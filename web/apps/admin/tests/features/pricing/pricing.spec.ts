import { describe, expect, it } from 'vitest'
import {
  commissionCentavos,
  estimateFareCentavos,
  formatDurationSeconds,
  parseFareForm,
  toFareForm,
  toPricingSnapshot,
  toPricingValuesPayload,
} from '@/features/pricing'
import { pricingPayload } from '../../support/fake-pricing-server'

describe('features/pricing', () => {
  const snapshot = toPricingSnapshot(pricingPayload())

  it('maps live pricing and timings', () => {
    expect(snapshot.pricing).toMatchObject({
      baseFareCentavos: 2000,
      perKilometerCentavos: 300,
      commissionBps: 1500,
      customized: false,
      updatedAt: '',
    })
    expect(snapshot.timings).toMatchObject({
      bidSessionSeconds: 90,
      reportingTimezone: 'Asia/Manila',
    })
  })

  it('round-trips the form in pesos and percent', () => {
    const form = toFareForm(snapshot.pricing)
    expect(form).toMatchObject({ baseFarePhp: 20, perKilometerPhp: 3, commissionPercent: 15 })
    const parsed = parseFareForm({ ...form, baseFarePhp: 25.5, commissionPercent: 12.5 })
    expect(parsed.ok).toBe(true)
    if (!parsed.ok) return
    expect(toPricingValuesPayload(parsed.values)).toEqual({
      base_fare: 2550,
      base_distance_km: 1,
      per_kilometer: 300,
      per_minute: 0,
      airport_surcharge: 400,
      fare_discount: 400,
      commission_bps: 1250,
    })
  })

  it('rejects prices outside the allowed limits', () => {
    const form = toFareForm(snapshot.pricing)
    const errors = [
      { ...form, baseFarePhp: 0 },
      { ...form, baseFarePhp: null },
      { ...form, baseDistanceKm: 51 },
      { ...form, perKilometerPhp: -1 },
      { ...form, perMinutePhp: 101 },
      { ...form, airportSurchargePhp: 1001 },
      { ...form, discountPhp: 20 },
      { ...form, commissionPercent: 51 },
    ].map((candidate) => parseFareForm(candidate))
    expect(errors.every((result) => !result.ok)).toBe(true)
  })

  it('estimates fares the same way trips are priced', () => {
    const values = snapshot.pricing
    expect(estimateFareCentavos(values, { distanceKm: 1, durationMinutes: 5 })).toBe(2000)
    expect(estimateFareCentavos(values, { distanceKm: 3, durationMinutes: 10 })).toBe(2600)
    expect(estimateFareCentavos(values, { distanceKm: 2.2, durationMinutes: 0 })).toBe(2600)
    expect(
      estimateFareCentavos(values, {
        distanceKm: 1,
        durationMinutes: 0,
        airport: true,
        discounted: true,
      }),
    ).toBe(2000)
    expect(commissionCentavos(2600, 1500)).toBe(390)
    expect(formatDurationSeconds(90)).toBe('90 seconds')
    expect(formatDurationSeconds(300)).toBe('5 minutes')
  })
})
