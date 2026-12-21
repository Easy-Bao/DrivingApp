import { computed } from 'vue'
import { fetchLostItemReports } from '@/features/support/data/lost-items-api'
import { toLostItemRecord } from '@/features/support/domain/lost-item-records'
import type { LostItemRecord } from '@/features/support/types'
import { useSharedLiveResource } from '@/shared'

export const LOST_ITEMS_REFRESH_MS = 60_000

export function useLostItems() {
  const resource = useSharedLiveResource('lost-item-reports', fetchLostItemReports, {
    intervalMs: LOST_ITEMS_REFRESH_MS,
    fallbackError: 'Unable to load lost item reports. Check your connection and try again.',
  })
  const reports = computed<LostItemRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toLostItemRecord),
  )

  return {
    reports,
    waitingCount: computed(() => reports.value.filter((item) => item.status === 'pending').length),
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}
