import { computed, type Ref } from 'vue'
import { fetchAuditEvents, type AuditView } from '@/features/audit/data/audit-api'
import { toAuditEntry } from '@/features/audit/domain/audit-records'
import type { AuditEntry } from '@/features/audit/types'
import { pagedListState, usePagedList } from '@/shared'

export const AUDIT_REFRESH_MS = 30_000

export interface AuditLogOptions {
  search?: Ref<string>
}

export function useAuditLog(view: Ref<AuditView>, options: AuditLogOptions = {}) {
  const list = usePagedList((request) => fetchAuditEvents(view.value, request), {
    sharedKey: 'audit-events',
    idOf: (event) => event.id,
    search: options.search,
    deps: [view],
    intervalMs: AUDIT_REFRESH_MS,
    fallbackError: 'Unable to load the audit log. Check your connection and try again.',
  })
  const entries = computed<AuditEntry[]>(() => list.items.value.map(toAuditEntry))
  return { entries, ...pagedListState(list) }
}
