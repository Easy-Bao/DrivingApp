import { httpClient } from '@/core/http/http-client'

export type AuditView = 'admins' | 'all'

export interface AuditEventPayload {
  id: number
  actor_id: number
  actor_name: string
  actor_role: string
  action: string
  target_type: string
  target_id: string
  outcome: string
  created_at: string
}

export interface AuditListPayload {
  view: AuditView
  items: AuditEventPayload[]
  has_more: boolean
}

export function fetchAuditEvents(view: AuditView): Promise<AuditListPayload> {
  return httpClient<AuditListPayload>(`/v1/admin/audit-events?view=${view}`)
}
