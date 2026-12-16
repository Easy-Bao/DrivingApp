export type TripStatus = 'Completed' | 'In Progress' | 'Dispatching' | 'Cancelled'

export interface TripPoint {
  latitude: number
  longitude: number
}

export interface TripCancellationInfo {
  reason: string
  responsibility: string
  details: string
  cancelledBy: string
  review: { note: string; reviewerName: string; reviewedAt: string } | null
}

export interface TripRecord {
  id: string
  rideId: number
  rider: string
  riderPhone: string
  driver: string | null
  driverId: number | null
  driverPhone: string | null
  plateNumber: string | null
  vehicleModel: string
  pickup: string
  dropoff: string
  pickupPoint: TripPoint | null
  dropoffPoint: TripPoint | null
  fareCentavos: number
  paymentMethod: string
  distanceKm: number | null
  durationMinutes: number | null
  status: TripStatus
  stage: string
  requestedAt: string
  completedAt: string | null
  cancellation: TripCancellationInfo | null
}

export interface TripTimelineEntry {
  id: number
  label: string
  detail: string
  actor: string
  at: string
}

export type BidSessionStatus = 'open' | 'accepted' | 'cancelled' | 'expired' | 'declined'
export type BidOfferStatus = 'pending' | 'accepted' | 'rejected'

export interface BidOffer {
  id: number
  driverName: string
  plate: string
  vehicleType: string
  fareCentavos: number
  status: BidOfferStatus
  createdAt: string
}

export interface BidSession {
  id: string
  sessionId: number
  bookingRef: string
  passenger: string
  passengerPhone: string
  pickup: string
  dropoff: string
  passengerOfferCentavos: number
  discount: string
  requestMode: 'Broadcast' | 'Requested Driver'
  targetDriver: string | null
  status: BidSessionStatus
  expiresAt: string
  createdAt: string
  distanceKm: number
  note: string
  offers: BidOffer[]
}

export type CancellationResponsibility =
  | 'passenger_fault'
  | 'driver_fault'
  | 'system_fault'
  | 'no_fault'
  | 'safety_related'
  | 'pending_review'
  | 'admin_override'

export type ReviewableResponsibility = Exclude<
  CancellationResponsibility,
  'pending_review' | 'admin_override'
>

export interface CancellationCase {
  id: string
  rideId: number
  tripId: string
  cancelledBy: string
  cancelledByRole: 'passenger' | 'driver' | 'admin' | ''
  hasDriver: boolean
  riderName: string
  driverName: string | null
  route: string
  reason: string
  details: string
  responsibility: CancellationResponsibility
  needsReview: boolean
  reviewNote: string
  reviewedBy: string
  reviewedAt: string | null
  requestedAt: string
  trip: TripRecord
}

export type ReporterRole = 'passenger' | 'driver'
export type ReportCategory =
  | 'accident'
  | 'driver_identity_mismatch'
  | 'fare_dispute'
  | 'fraud'
  | 'harassment'
  | 'no_show'
  | 'non_payment'
  | 'prohibited_cargo'
  | 'property_damage'
  | 'route_issue'
  | 'threat_or_violence'
  | 'unsafe_driving'
  | 'vehicle_mismatch'
  | 'other'
export type ReportSeverity = 'standard' | 'high' | 'critical'
export type ReportStatus = 'submitted' | 'under_review' | 'resolved' | 'dismissed'

export interface SafetyReportRecord {
  id: string
  reportId: number
  tripId: string
  reporterRole: ReporterRole
  reporterName: string
  reporterPhone: string
  reportedParty: string
  reportedPhone: string
  corridor: string
  category: ReportCategory
  severity: ReportSeverity
  status: ReportStatus
  narrative: string
  moderationNote: string
  reviewedBy: string
  reviewedAt: string | null
  submittedAt: string
}

export type SosSeverity = 'Critical' | 'High'
export type SosStatus = 'Active' | 'Resolved'

export interface SosIncident {
  id: string
  eventId: number
  tripId: string
  triggeredBy: string
  reason: string
  details: string
  driverName: string
  driverPhone: string
  driverPlate: string
  riderName: string
  riderPhone: string
  corridor: string
  coords: string
  latitude: number | null
  longitude: number | null
  timeTriggered: string
  severity: SosSeverity
  status: SosStatus
  resolutionSummary: string
  resolvedBy: string
  resolvedAt: string | null
}
