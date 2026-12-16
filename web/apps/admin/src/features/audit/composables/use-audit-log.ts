import { computed, type Ref } from 'vue'
import { fetchAuditEvents, type AuditView } from '@/features/audit/data/audit-api'
import { toAuditEntry } from '@/features/audit/domain/audit-records'
import type { AuditEntry } from '@/features/audit/types'
import { useLiveResource } from '@/shared'

export const AUDIT_REFRESH_MS = 30_000

export function useAuditLog(view: Ref<AuditView>) {
  const resource = useLiveResource(() => fetchAuditEvents(view.value), {
    intervalMs: AUDIT_REFRESH_MS,
    deps: [view],
    fallbackError: 'Unable to load the audit log. Check your connection and try again.',
  })
  const entries = computed<AuditEntry[]>(() => (resource.data.value?.items ?? []).map(toAuditEntry))
  return {
    entries,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}
