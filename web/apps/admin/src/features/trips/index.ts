import { resetSafetyForTesting } from '@/features/trips/composables/use-safety'

export type {
  BidOffer,
  BidOfferStatus,
  BidSession,
  BidSessionStatus,
  CancellationCase,
  CancellationResponsibility,
  DisputeStatus,
  ReportCategory,
  ReportSeverity,
  ReportStatus,
  ReporterRole,
  SafetyReportRecord,
  SosIncident,
  SosSeverity,
  SosStatus,
  TripActionResult,
  TripPoint,
  TripRecord,
  TripStatus,
  TripTimelineEntry,
} from '@/features/trips/types'

export { SAFETY_CATEGORY_LABELS } from '@/features/trips/data/trips.seed'
export {
  TRIPS_REFRESH_MS,
  tripStatusTone,
  useTripList,
  useTrips,
  useTripTimeline,
} from '@/features/trips/composables/use-trips'
export {
  bidSessionStatusTone,
  useBiddingSessions,
  useLiveDispatch,
} from '@/features/trips/composables/use-dispatch'
export {
  formatKilometres,
  formatMinutes,
  humanize,
  toBidSession,
  toTripRecord,
} from '@/features/trips/domain/trip-records'
export type {
  BidSessionPayload,
  TripDetailPayload,
  TripEventPayload,
  TripPayload,
} from '@/features/trips/data/trips-api'
export {
  formatSafetyStatusLabel,
  safetySeverityTone,
  safetyStatusTone,
  useCancellationDisputes,
  useSafetyReports,
  useSosAlerts,
  type ModerateReportInput,
  type ResolveDisputeInput,
} from '@/features/trips/composables/use-safety'

export { default as SosLocationModal } from '@/features/trips/components/SosLocationModal.vue'
export { default as TripDetailsModal } from '@/features/trips/components/TripDetailsModal.vue'

export function resetTripsForTesting(): void {
  resetSafetyForTesting()
}
