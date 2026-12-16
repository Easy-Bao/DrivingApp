import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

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

export function fetchAuditEvents(
  view: AuditView,
  request: ListPageRequest = {},
): Promise<ListPagePayload<AuditEventPayload>> {
  return httpClient<ListPagePayload<AuditEventPayload>>(
    withListQuery('/v1/admin/audit-events', request, { view }),
  )
}
