import { httpClient } from '@/core/http/http-client'

export interface ApplicationDocumentPayload {
  id: number
  document_type: string
  status: string
  content_type: string
  submitted_at: string
  rejection_reason: string
  expires_on: string | null
}

export interface DriverApplicationPayload {
  driver_id: number
  name: string
  email: string
  phone: string
  vehicle_type: string
  plate_number: string
  status: 'incomplete' | 'pending_review' | 'needs_reupload' | 'approved'
  account_status: string
  applied_at: string
  documents: ApplicationDocumentPayload[]
}

export interface DriverApplicationListPayload {
  items: DriverApplicationPayload[]
  has_more: boolean
}

export function fetchDriverApplications(): Promise<DriverApplicationListPayload> {
  return httpClient<DriverApplicationListPayload>('/v1/admin/driver-applications')
}

export function fetchDriverApplication(driverId: number): Promise<DriverApplicationPayload> {
  return httpClient<DriverApplicationPayload>(`/v1/admin/driver-applications/${driverId}`)
}
