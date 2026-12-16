export type ReportRange = 'today' | 'last-7-days' | 'last-30-days' | 'this-quarter'

export type ReportKind =
  | 'trips'
  | 'revenue'
  | 'drivers'
  | 'riders'
  | 'cancellations'
  | 'peak-hours'
  | 'document-expiry'

export interface ReportPayload<Row> {
  report: ReportKind
  range: ReportRange
  from: string
  to: string
  timezone: string
  rows: Row[]
}

export interface TripDayRow {
  day: string
  requested: number
  completed: number
  cancelled: number
  distance_km: number
  completed_fares: number
}

export interface RevenueDayRow {
  day: string
  completed: number
  paid: number
  gross_paid: number
  commission: number
  driver_payout: number
  unconfirmed: number
}

export interface DriverPerformanceRow {
  driver_id: number
  name: string
  plate_number: string
  completed: number
  driver_cancelled: number
  completed_fares: number
  offers: number
  offers_won: number
  rating: number
  ratings: number
}

export interface RiderCohortRow {
  cohort: string
  riders: number
  active_riders: number
  completed: number
  cancelled: number
  spend: number
}

export interface CancellationRow {
  reason: string
  cancelled_by: string
  responsibility: string
  cancellations: number
  lost_fares: number
}

export interface PeakHourRow {
  hour: number
  requested: number
  completed: number
  cancelled: number
  average_fare: number
}

export interface DocumentExpiryRow {
  month: string
  document_type: string
  documents: number
}
