import type { PricingPayload, PricingValuesPayload } from '@/features/pricing/data/pricing-api'
import type { FareForm, FareValues, PricingSnapshot } from '@/features/pricing/types'

export const PRICING_LIMITS = {
  maxBaseFareCentavos: 100_000,
  maxDistanceKm: 50,
  maxPerKilometerCentavos: 50_000,
  maxPerMinuteCentavos: 10_000,
  maxAirportSurchargeCentavos: 100_000,
  maxCommissionBps: 5_000,
} as const

export function toPricingSnapshot(payload: PricingPayload): PricingSnapshot {
  const { pricing, operations } = payload
  return {
    pricing: {
      baseFareCentavos: pricing.base_fare,
      baseDistanceKm: pricing.base_distance_km,
      perKilometerCentavos: pricing.per_kilometer,
      perMinuteCentavos: pricing.per_minute,
      airportSurchargeCentavos: pricing.airport_surcharge,
      discountCentavos: pricing.fare_discount,
      commissionBps: pricing.commission_bps,
      airportZone: {
        latitude: pricing.airport_zone.latitude,
        longitude: pricing.airport_zone.longitude,
        radiusMeters: pricing.airport_zone.radius_meters,
      },
      customized: pricing.customized,
      updatedAt: pricing.updated_at ?? '',
      updatedByName: pricing.updated_by_name,
    },
    timings: {
      passengerWaitSeconds: operations.passenger_wait_seconds,
      driverLocationMaxAgeSeconds: operations.driver_location_max_age_seconds,
      arrivalRadiusMeters: operations.arrival_radius_meters,
      bidSessionSeconds: operations.bid_session_seconds,
      reportingTimezone: operations.reporting_timezone,
    },
  }
}

export function toFareForm(values: FareValues): FareForm {
  return {
    baseFarePhp: values.baseFareCentavos / 100,
    baseDistanceKm: values.baseDistanceKm,
    perKilometerPhp: values.perKilometerCentavos / 100,
    perMinutePhp: values.perMinuteCentavos / 100,
    airportSurchargePhp: values.airportSurchargeCentavos / 100,
    discountPhp: values.discountCentavos / 100,
    commissionPercent: values.commissionBps / 100,
  }
}

function toCentavos(php: number | null): number {
  return php === null || !Number.isFinite(php) ? Number.NaN : Math.round(php * 100)
}

function inRange(value: number, min: number, max: number): boolean {
  return Number.isFinite(value) && value >= min && value <= max
}

export type FareFormResult = { ok: true; values: FareValues } | { ok: false; error: string }
export type FareFieldErrors = Partial<Record<keyof FareForm, string>>

function buildFareValues(form: FareForm): FareValues {
  return {
    baseFareCentavos: toCentavos(form.baseFarePhp),
    baseDistanceKm: form.baseDistanceKm === null ? Number.NaN : Number(form.baseDistanceKm),
    perKilometerCentavos: toCentavos(form.perKilometerPhp),
    perMinuteCentavos: toCentavos(form.perMinutePhp),
    airportSurchargeCentavos: toCentavos(form.airportSurchargePhp),
    discountCentavos: toCentavos(form.discountPhp),
    commissionBps:
      form.commissionPercent === null ? Number.NaN : Math.round(form.commissionPercent * 100),
  }
}

export function validateFareFields(form: FareForm): FareFieldErrors {
  const values = buildFareValues(form)
  const errors: FareFieldErrors = {}
  if (!inRange(values.baseFareCentavos, 1, PRICING_LIMITS.maxBaseFareCentavos)) {
    errors.baseFarePhp = 'Base fare must be between ₱0.01 and ₱1,000.'
  }
  if (!inRange(values.baseDistanceKm, 0, PRICING_LIMITS.maxDistanceKm)) {
    errors.baseDistanceKm = 'Included distance must be between 0 and 50 km.'
  }
  if (!inRange(values.perKilometerCentavos, 0, PRICING_LIMITS.maxPerKilometerCentavos)) {
    errors.perKilometerPhp = 'Per kilometer rate must be between ₱0 and ₱500.'
  }
  if (!inRange(values.perMinuteCentavos, 0, PRICING_LIMITS.maxPerMinuteCentavos)) {
    errors.perMinutePhp = 'Per minute rate must be between ₱0 and ₱100.'
  }
  if (!inRange(values.airportSurchargeCentavos, 0, PRICING_LIMITS.maxAirportSurchargeCentavos)) {
    errors.airportSurchargePhp = 'Airport surcharge must be between ₱0 and ₱1,000.'
  }
  if (
    !Number.isFinite(values.discountCentavos) ||
    values.discountCentavos < 0 ||
    (Number.isFinite(values.baseFareCentavos) && values.discountCentavos >= values.baseFareCentavos)
  ) {
    errors.discountPhp = 'Discount must be at least ₱0 and below the base fare.'
  }
  if (!inRange(values.commissionBps, 0, PRICING_LIMITS.maxCommissionBps)) {
    errors.commissionPercent = 'Commission must be between 0% and 50%.'
  }
  return errors
}

export function parseFareForm(form: FareForm): FareFormResult {
  const values = buildFareValues(form)
  const errors = validateFareFields(form)
  const firstError = Object.values(errors)[0]
  if (firstError) return { ok: false, error: firstError }
  return { ok: true, values }
}

export function toPricingValuesPayload(values: FareValues): PricingValuesPayload {
  return {
    base_fare: values.baseFareCentavos,
    base_distance_km: values.baseDistanceKm,
    per_kilometer: values.perKilometerCentavos,
    per_minute: values.perMinuteCentavos,
    airport_surcharge: values.airportSurchargeCentavos,
    fare_discount: values.discountCentavos,
    commission_bps: values.commissionBps,
  }
}

export function sameFareValues(left: FareValues, right: FareValues): boolean {
  return (
    left.baseFareCentavos === right.baseFareCentavos &&
    left.baseDistanceKm === right.baseDistanceKm &&
    left.perKilometerCentavos === right.perKilometerCentavos &&
    left.perMinuteCentavos === right.perMinuteCentavos &&
    left.airportSurchargeCentavos === right.airportSurchargeCentavos &&
    left.discountCentavos === right.discountCentavos &&
    left.commissionBps === right.commissionBps
  )
}

export interface SampleTrip {
  distanceKm: number
  durationMinutes: number
  discounted?: boolean
  airport?: boolean
}

export function estimateFareCentavos(values: FareValues, trip: SampleTrip): number {
  const extraKm = trip.distanceKm - values.baseDistanceKm
  const billableKm = Math.max(0, Math.ceil(extraKm - 1e-6))
  const total =
    values.baseFareCentavos +
    billableKm * values.perKilometerCentavos +
    Math.round(trip.durationMinutes * values.perMinuteCentavos) +
    (trip.airport ? values.airportSurchargeCentavos : 0) -
    (trip.discounted ? values.discountCentavos : 0)
  return Math.max(0, Math.trunc(total))
}

export function commissionCentavos(fareCentavos: number, commissionBps: number): number {
  return Math.floor((fareCentavos * commissionBps) / 10_000)
}

export function formatDurationSeconds(seconds: number): string {
  if (!Number.isFinite(seconds) || seconds <= 0) return '—'
  if (seconds % 60 === 0) {
    const minutes = seconds / 60
    return minutes === 1 ? '1 minute' : `${minutes} minutes`
  }
  return seconds === 1 ? '1 second' : `${seconds} seconds`
}
