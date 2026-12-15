import { httpClient } from '@/core/http/http-client'
import type { TripPartyPayload, TripPointPayload } from '@/features/trips/data/trips-api'

export interface SafetyReportPayload {
  id: number
  ride_id: number
  reference: string
  reporter_role: string
  category: string
  severity: string
  description: string
  status: string
  submitted_at: string
  reporter: TripPartyPayload
  reported: TripPartyPayload
  pickup: string
  dropoff: string
  review_note: string
  reviewed_at: string | null
  reviewer_name: string
}

export interface EmergencyStopPayload {
  id: number
  ride_id: number
  reference: string
  reason: string
  details: string
  from_status: string
  critical: boolean
  triggered_at: string
  triggered_by_name: string
  triggered_by_role: string
  passenger: TripPartyPayload
  driver: TripPartyPayload
  plate_number: string
  vehicle_type: string
  pickup: { name: string; point: TripPointPayload | null }
  dropoff: { name: string; point: TripPointPayload | null }
  resolution_summary: string
  resolved_at: string | null
  resolver_name: string
}

export interface SafetyListPayload<T> {
  items: T[]
  has_more: boolean
}

export function fetchSafetyReports(): Promise<SafetyListPayload<SafetyReportPayload>> {
  return httpClient<SafetyListPayload<SafetyReportPayload>>('/v1/admin/safety-reports')
}

export function submitSafetyReview(reportId: number, status: string, note: string): Promise<void> {
  return httpClient<void>(`/v1/admin/safety-reports/${reportId}/review`, {
    method: 'POST',
    body: JSON.stringify({ status, note }),
  })
}

export function fetchEmergencyStops(): Promise<SafetyListPayload<EmergencyStopPayload>> {
  return httpClient<SafetyListPayload<EmergencyStopPayload>>('/v1/admin/emergencies')
}

export function resolveEmergencyStop(eventId: number, summary: string): Promise<void> {
  return httpClient<void>(`/v1/admin/emergencies/${eventId}/resolve`, {
    method: 'POST',
    body: JSON.stringify({ summary }),
  })
}

export function submitCancellationReview(
  rideId: number,
  responsibility: string,
  note: string,
): Promise<void> {
  return httpClient<void>(`/v1/admin/trips/${rideId}/cancellation-review`, {
    method: 'POST',
    body: JSON.stringify({ responsibility, note }),
  })
}
