export interface FareValues {
  baseFareCentavos: number
  baseDistanceKm: number
  perKilometerCentavos: number
  perMinuteCentavos: number
  airportSurchargeCentavos: number
  discountCentavos: number
  commissionBps: number
}

export interface PricingSettings extends FareValues {
  airportZone: { latitude: number; longitude: number; radiusMeters: number }
  customized: boolean
  updatedAt: string
  updatedByName: string
}

export interface RideTimings {
  passengerWaitSeconds: number
  driverLocationMaxAgeSeconds: number
  arrivalRadiusMeters: number
  bidSessionSeconds: number
  reportingTimezone: string
}

export interface PricingSnapshot {
  pricing: PricingSettings
  timings: RideTimings
}

export interface FareForm {
  baseFarePhp: number | null
  baseDistanceKm: number | null
  perKilometerPhp: number | null
  perMinutePhp: number | null
  airportSurchargePhp: number | null
  discountPhp: number | null
  commissionPercent: number | null
}

export type PricingSaveResult = { ok: true } | { ok: false; error: string }
