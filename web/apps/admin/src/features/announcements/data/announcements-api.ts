import { httpClient } from '@/core/http/http-client'
import type { AnnouncementAudience, AnnouncementDraft } from '@/features/announcements/types'

export interface AnnouncementPayload {
  id: number
  audience: AnnouncementAudience
  title: string
  body: string
  recipient_count: number
  sent_by_name: string
  created_at: string
}

export function fetchAnnouncements(): Promise<{ items: AnnouncementPayload[] }> {
  return httpClient<{ items: AnnouncementPayload[] }>('/v1/admin/announcements')
}

export function sendAnnouncement(
  draft: AnnouncementDraft,
  idempotencyKey: string,
): Promise<AnnouncementPayload> {
  return httpClient<AnnouncementPayload>('/v1/admin/announcements', {
    method: 'POST',
    headers: { 'Idempotency-Key': idempotencyKey },
    body: JSON.stringify(draft),
  })
}
