import { HttpClientError, httpClient, httpRequest } from '@/core/http/http-client'
import type { DocumentView } from '@/features/documents/types'

export interface DriverDocumentPayload {
  id: number
  driver_id: number
  driver_name: string
  driver_email: string
  driver_phone: string
  vehicle_type: string
  plate_number: string
  document_type: string
  status: string
  content_type: string
  size_bytes: number
  submitted_at: string
  reviewed_at: string | null
  reviewer_name: string
  rejection_reason: string
  expires_on: string | null
  expiry_reminder_sent_at: string | null
  replaced: boolean
}

export interface DriverDocumentListPayload {
  view: DocumentView
  items: DriverDocumentPayload[]
  has_more: boolean
}

export function fetchDocumentQueue(view: DocumentView): Promise<DriverDocumentListPayload> {
  return httpClient<DriverDocumentListPayload>(
    `/v1/admin/documents/queue?view=${encodeURIComponent(view)}`,
  )
}

export function submitDocumentReview(
  id: number,
  body: { status: 'approved' | 'rejected'; reason?: string; expires_on?: string },
): Promise<unknown> {
  return httpClient(`/v1/admin/documents/${id}/review`, {
    method: 'PATCH',
    body: JSON.stringify(body),
  })
}

export function requestDocumentReopen(id: number): Promise<unknown> {
  return httpClient(`/v1/admin/documents/${id}/reopen`, { method: 'POST' })
}

export function sendExpiryReminder(id: number): Promise<unknown> {
  return httpClient(`/v1/admin/documents/${id}/expiry-reminder`, { method: 'POST' })
}

export function sendDueExpiryReminders(): Promise<{ reminded: number }> {
  return httpClient<{ reminded: number }>('/v1/admin/documents/expiry-reminders', {
    method: 'POST',
  })
}

export async function fetchDocumentContent(id: number): Promise<Blob> {
  const response = await httpRequest(`/v1/admin/documents/${id}/content`, {
    headers: { Accept: '*/*' },
  })
  if (!response.ok) {
    let message = 'Unable to open this document.'
    try {
      const payload = (await response.json()) as { message?: string; error?: string }
      if (typeof payload.message === 'string' && payload.message.trim()) {
        message = payload.message.trim()
      } else if (typeof payload.error === 'string' && payload.error.trim()) {
        message = payload.error.trim()
      }
    } catch {
      // Keep fallback message when body is not JSON.
    }
    throw new HttpClientError(message, response.status)
  }
  return response.blob()
}
