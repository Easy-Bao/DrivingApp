import type { EmergencyStopPayload, SafetyReportPayload } from '@/features/trips/data/safety-api'
import { humanize } from '@/features/trips/domain/trip-records'
import type {
  CancellationCase,
  CancellationResponsibility,
  ReportCategory,
  ReportSeverity,
  ReportStatus,
  SafetyReportRecord,
  SosIncident,
  TripRecord,
} from '@/features/trips/types'

export const RESPONSIBILITY_LABELS: Record<CancellationResponsibility, string> = {
  passenger_fault: 'Rider Fault',
  driver_fault: 'Driver Fault',
  system_fault: 'System Fault',
  no_fault: 'No Fault',
  safety_related: 'Safety Related',
  pending_review: 'Needs Review',
  admin_override: 'Admin Override',
}

export const SAFETY_CATEGORY_LABELS: Record<ReportCategory, string> = {
  accident: 'Traffic Accident',
  driver_identity_mismatch: 'Driver Identity Mismatch',
  fare_dispute: 'Fare Dispute',
  fraud: 'Suspected Fraud',
  harassment: 'Harassment',
  no_show: 'No Show',
  non_payment: 'Non-payment',
  prohibited_cargo: 'Prohibited Cargo',
  property_damage: 'Property Damage',
  route_issue: 'Route Issue',
  threat_or_violence: 'Threat or Violence',
  unsafe_driving: 'Unsafe Driving',
  vehicle_mismatch: 'Vehicle or Plate Mismatch',
  other: 'Other Concern',
}

function pick<T extends string>(value: string, allowed: readonly T[], fallback: T): T {
  return allowed.find((item) => item === value) ?? fallback
}

const RESPONSIBILITIES = Object.keys(RESPONSIBILITY_LABELS) as CancellationResponsibility[]
const CATEGORIES = Object.keys(SAFETY_CATEGORY_LABELS) as ReportCategory[]
const SEVERITIES: readonly ReportSeverity[] = ['standard', 'high', 'critical']
const STATUSES: readonly ReportStatus[] = ['submitted', 'under_review', 'resolved', 'dismissed']

function partyLabel(role: string, name: string): string {
  const who = role === 'passenger' ? 'Rider' : role === 'driver' ? 'Driver' : 'Admin'
  return name ? `${who} (${name})` : who
}

export function toCancellationCase(trip: TripRecord): CancellationCase | null {
  const cancellation = trip.cancellation
  if (!cancellation) return null
  const responsibility = pick(cancellation.responsibility, RESPONSIBILITIES, 'pending_review')
  const cancelledByName =
    cancellation.cancelledBy === 'passenger'
      ? trip.rider
      : cancellation.cancelledBy === 'driver'
        ? (trip.driver ?? '')
        : ''
  return {
    id: `CAN-${trip.rideId}`,
    rideId: trip.rideId,
    tripId: trip.id,
    cancelledBy: cancellation.cancelledBy
      ? partyLabel(cancellation.cancelledBy, cancelledByName)
      : 'System',
    route: `${trip.pickup} → ${trip.dropoff}`,
    reason: humanize(cancellation.reason) || 'No reason given',
    details: cancellation.details,
    responsibility,
    needsReview: responsibility === 'pending_review',
    reviewNote: cancellation.review?.note ?? '',
    reviewedBy: cancellation.review?.reviewerName ?? '',
    reviewedAt: cancellation.review?.reviewedAt ?? null,
    requestedAt: trip.requestedAt,
  }
}

export function toSafetyReport(payload: SafetyReportPayload): SafetyReportRecord {
  return {
    id: `RPT-${payload.id}`,
    reportId: payload.id,
    tripId: payload.reference,
    reporterRole: payload.reporter_role === 'driver' ? 'driver' : 'passenger',
    reporterName: payload.reporter.name || 'Unnamed',
    reporterPhone: payload.reporter.phone,
    reportedParty: payload.reported.name || 'Unnamed',
    reportedPhone: payload.reported.phone,
    corridor: [payload.pickup, payload.dropoff].filter(Boolean).join(' → '),
    category: pick(payload.category, CATEGORIES, 'other'),
    severity: pick(payload.severity, SEVERITIES, 'standard'),
    status: pick(payload.status, STATUSES, 'submitted'),
    narrative: payload.description,
    moderationNote: payload.review_note,
    reviewedBy: payload.reviewer_name,
    reviewedAt: payload.reviewed_at,
    submittedAt: payload.submitted_at,
  }
}

export function toSosIncident(payload: EmergencyStopPayload): SosIncident {
  const point = payload.pickup.point
  return {
    id: `SOS-${payload.id}`,
    eventId: payload.id,
    tripId: payload.reference,
    triggeredBy: partyLabel(payload.triggered_by_role, payload.triggered_by_name),
    reason: humanize(payload.reason),
    details: payload.details,
    driverName: payload.driver.name || 'Driver',
    driverPhone: payload.driver.phone,
    driverPlate: payload.plate_number,
    riderName: payload.passenger.name || 'Rider',
    riderPhone: payload.passenger.phone,
    corridor: [payload.pickup.name, payload.dropoff.name].filter(Boolean).join(' → '),
    coords: point ? `${point.latitude.toFixed(4)}, ${point.longitude.toFixed(4)}` : '',
    latitude: point?.latitude ?? null,
    longitude: point?.longitude ?? null,
    timeTriggered: payload.triggered_at,
    severity: payload.critical ? 'Critical' : 'High',
    status: payload.resolved_at ? 'Resolved' : 'Active',
    resolutionSummary: payload.resolution_summary,
    resolvedBy: payload.resolver_name,
    resolvedAt: payload.resolved_at,
  }
}
