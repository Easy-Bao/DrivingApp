import type {
  BidSessionPayload,
  TripEventPayload,
  TripPayload,
} from '@/features/trips/data/trips-api'
import type {
  BidOfferStatus,
  BidSession,
  BidSessionStatus,
  CancellationResponsibility,
  TripRecord,
  TripStatus,
  TripTimelineEntry,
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

export function cancellationResponsibilityLabel(value: string): string {
  if (value in RESPONSIBILITY_LABELS) {
    return RESPONSIBILITY_LABELS[value as CancellationResponsibility]
  }
  return humanize(value)
}

const STAGE_LABELS: Record<string, string> = {
  requested: 'Finding a driver',
  assigned: 'Driver assigned',
  accepted: 'Driver on the way',
  arrived: 'Driver at pickup',
  in_transit: 'On the trip',
  completed: 'Completed',
  cancelled: 'Cancelled',
}

export function tripStatus(status: string): TripStatus {
  if (status === 'completed') return 'Completed'
  if (status === 'cancelled') return 'Cancelled'
  if (status === 'requested') return 'Dispatching'
  return 'In Progress'
}

export function humanize(value: string): string {
  const text = value.replace(/[_.]+/g, ' ').trim()
  return text ? text.charAt(0).toUpperCase() + text.slice(1) : ''
}

export function formatMinutes(minutes: number | null): string {
  if (minutes === null) return '—'
  const rounded = Math.max(0, Math.round(minutes))
  if (rounded < 60) return `${rounded} min`
  return `${Math.floor(rounded / 60)} h ${rounded % 60} min`
}

export function formatKilometres(distance: number | null): string {
  return distance === null ? '—' : `${distance.toFixed(1)} km`
}

export function toTripRecord(payload: TripPayload): TripRecord {
  return {
    id: payload.reference,
    rideId: payload.id,
    rider: payload.passenger.name || 'Rider',
    riderPhone: payload.passenger.phone,
    driver: payload.driver ? payload.driver.name || 'Driver' : null,
    driverId: payload.driver?.id ?? null,
    driverPhone: payload.driver?.phone || null,
    plateNumber: payload.plate_number || null,
    vehicleModel: payload.vehicle_type || '—',
    pickup: payload.pickup.name || 'Pinned pickup',
    dropoff: payload.dropoff.name || 'Pinned drop-off',
    pickupPoint: payload.pickup.point,
    dropoffPoint: payload.dropoff.point,
    fareCentavos: payload.fare_amount,
    paymentMethod: humanize(payload.payment_method || 'cash'),
    distanceKm: payload.distance_km,
    durationMinutes: payload.duration_minutes,
    status: tripStatus(payload.status),
    stage: STAGE_LABELS[payload.status] ?? humanize(payload.status),
    requestedAt: payload.requested_at,
    completedAt: payload.completed_at,
    cancellation: payload.cancellation
      ? {
          reason: payload.cancellation.reason,
          responsibility: payload.cancellation.responsibility,
          details: payload.cancellation.details,
          cancelledBy: payload.cancellation.cancelled_by,
          review: payload.cancellation.review
            ? {
                note: payload.cancellation.review.note,
                reviewerName: payload.cancellation.review.reviewer_name,
                reviewedAt: payload.cancellation.review.reviewed_at,
              }
            : null,
        }
      : null,
  }
}

function eventLabel(event: TripEventPayload): string {
  if (event.type === 'ride.emergency_stopped') return 'Emergency stop'
  if (event.type === 'ride.cancelled') return 'Cancelled'
  if (event.type === 'ride.cancellation_reviewed') return 'Cancellation reviewed'
  return STAGE_LABELS[event.to_status] ?? humanize(event.to_status || event.type)
}

export function toTimelineEntry(event: TripEventPayload): TripTimelineEntry {
  const verdict =
    event.type === 'ride.cancellation_reviewed' && event.responsibility
      ? cancellationResponsibilityLabel(event.responsibility)
      : ''
  const detail = [verdict, humanize(event.reason), event.details].filter(Boolean).join(' · ')
  const role = event.actor_role === 'passenger' ? 'Rider' : humanize(event.actor_role)
  return {
    id: event.id,
    label: eventLabel(event),
    detail,
    actor: event.actor_name ? `${event.actor_name} (${role})` : role,
    at: event.at,
  }
}

const SESSION_STATUSES: readonly BidSessionStatus[] = [
  'open',
  'accepted',
  'cancelled',
  'expired',
  'declined',
]
const OFFER_STATUSES: readonly BidOfferStatus[] = ['pending', 'accepted', 'rejected']

export function toBidSession(payload: BidSessionPayload, now = Date.now()): BidSession {
  const rawStatus = SESSION_STATUSES.find((status) => status === payload.status) ?? 'expired'
  const lapsed = rawStatus === 'open' && Date.parse(payload.expires_at) <= now
  return {
    id: `BID-${payload.id}`,
    sessionId: payload.id,
    bookingRef: payload.reference,
    passenger: payload.passenger.name || 'Rider',
    passengerPhone: payload.passenger.phone,
    pickup: payload.pickup,
    dropoff: payload.dropoff,
    passengerOfferCentavos: payload.offered_fare,
    discount: payload.fare_discount ? humanize(payload.fare_discount) : '',
    requestMode: payload.target_driver ? 'Requested Driver' : 'Broadcast',
    targetDriver: payload.target_driver ? payload.target_driver.name || 'Driver' : null,
    status: lapsed ? 'expired' : rawStatus,
    expiresAt: payload.expires_at,
    createdAt: payload.created_at,
    distanceKm: payload.distance_km,
    note: payload.note,
    offers: payload.offers.map((offer) => ({
      id: offer.id,
      driverName: offer.driver_name || 'Driver',
      plate: offer.plate_number,
      vehicleType: offer.vehicle_type,
      fareCentavos: offer.fare_amount,
      status: OFFER_STATUSES.find((status) => status === offer.status) ?? 'rejected',
      createdAt: offer.created_at,
    })),
  }
}
