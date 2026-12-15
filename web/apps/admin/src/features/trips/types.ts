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
  | 'operator_override'

export type DisputeStatus =
  | 'Under Review'
  | 'Resolved (Fee Upheld)'
  | 'Fee Waived & Overridden'
  | 'Closed'

export interface CancellationCase {
  id: string
  tripId: string
  cancelledBy: string
  route: string
  reason: string
  responsibility: CancellationResponsibility
  cancellationFeeCentavos: number
  feeChargedTo: string
  disputeStatus: DisputeStatus
  timestamp: string
}

export type ReporterRole = 'passenger' | 'driver'
export type ReportCategory =
  | 'unsafe_driving'
  | 'fare_dispute'
  | 'driver_identity_mismatch'
  | 'vehicle_mismatch'
  | 'harassment'
  | 'threat_or_violence'
  | 'route_issue'
  | 'fraud'
  | 'accident'
  | 'other'
export type ReportSeverity = 'standard' | 'high' | 'critical'
export type ReportStatus = 'submitted' | 'under_review' | 'resolved' | 'dismissed'

export interface SafetyReportRecord {
  id: string
  tripId: string
  reporterRole: ReporterRole
  reporterName: string
  reporterPhone: string
  reportedParty: string
  corridor: string
  category: ReportCategory
  severity: ReportSeverity
  status: ReportStatus
  narrative: string
  moderationNote?: string
  submittedAt: string
}

export type SosSeverity = 'Critical' | 'High'
export type SosStatus = 'Active' | 'Resolved'

export interface SosIncident {
  id: string
  tripId: string
  triggeredBy: string
  driverName: string
  driverPhone: string
  driverPlate: string
  riderName: string
  riderPhone: string
  corridor: string
  coords: string
  latitude: number
  longitude: number
  timeTriggered: string
  severity: SosSeverity
  status: SosStatus
  responderNotified: boolean
  resolutionSummary?: string
}

export type TripActionResult = { ok: true } | { ok: false; error: string }
