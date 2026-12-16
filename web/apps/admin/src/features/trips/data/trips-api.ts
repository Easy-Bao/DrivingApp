import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

export interface TripPointPayload {
  latitude: number
  longitude: number
}

export interface TripPartyPayload {
  id: number
  name: string
  phone: string
}

export interface TripPayload {
  id: number
  reference: string
  status: string
  fare_amount: number
  ride_type: string
  payment_method: string
  pickup: { name: string; point: TripPointPayload | null }
  dropoff: { name: string; point: TripPointPayload | null }
  distance_km: number | null
  duration_minutes: number | null
  requested_at: string
  completed_at: string | null
  passenger: TripPartyPayload
  driver: TripPartyPayload | null
  vehicle_type: string
  plate_number: string
  cancellation: {
    reason: string
    responsibility: string
    details: string
    cancelled_by: string
    review?: {
      responsibility: string
      note: string
      reviewer_name: string
      reviewed_at: string
    } | null
  } | null
}

export interface TripEventPayload {
  id: number
  type: string
  from_status: string
  to_status: string
  reason: string
  responsibility: string
  details: string
  at: string
  actor_name: string
  actor_role: string
}

export interface TripDetailPayload extends TripPayload {
  events: TripEventPayload[]
}

export interface BidOfferPayload {
  id: number
  driver_id: number
  driver_name: string
  plate_number: string
  vehicle_type: string
  fare_amount: number
  status: string
  created_at: string
}

export interface BidSessionPayload {
  id: number
  reference: string
  status: string
  ride_type: string
  pickup: string
  dropoff: string
  note: string
  distance_km: number
  duration_minutes: number
  offered_fare: number
  fare_discount: string
  expires_at: string
  created_at: string
  passenger: TripPartyPayload
  target_driver: TripPartyPayload | null
  accepted_driver_id: number
  offers: BidOfferPayload[]
}

export interface ListPayload<T> {
  view: string
  items: T[]
  has_more: boolean
}

export type TripView = 'all' | 'active' | 'cancelled' | 'pending_review'
export type BidSessionView = 'all' | 'open'

export function fetchTrips(
  view: TripView,
  request: ListPageRequest = {},
): Promise<ListPagePayload<TripPayload>> {
  return httpClient<ListPagePayload<TripPayload>>(
    withListQuery('/v1/admin/trips', request, { view }),
  )
}

export function fetchTrip(rideId: number): Promise<TripDetailPayload> {
  return httpClient<TripDetailPayload>(`/v1/admin/trips/${rideId}`)
}

export function fetchBidSessions(view: BidSessionView): Promise<ListPayload<BidSessionPayload>> {
  return httpClient<ListPayload<BidSessionPayload>>(`/v1/admin/bid-sessions?view=${view}`)
}
