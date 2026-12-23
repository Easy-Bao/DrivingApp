import { computed, type Ref } from 'vue'
import { fetchLostItemReports } from '@/features/support/data/lost-items-api'
import { toLostItemRecord } from '@/features/support/domain/lost-item-records'
import type { LostItemRecord } from '@/features/support/types'
import { pagedListState, usePagedList } from '@/shared'

const LOST_ITEMS_REFRESH_MS = 60_000

export interface LostItemOptions {
  search?: Ref<string>
}

export function useLostItems(options: LostItemOptions = {}) {
  const list = usePagedList(fetchLostItemReports, {
    sharedKey: 'lost-item-reports',
    idOf: (report) => report.id,
    search: options.search,
    intervalMs: LOST_ITEMS_REFRESH_MS,
    fallbackError: 'Unable to load lost item reports. Check your connection and try again.',
  })
  const reports = computed<LostItemRecord[]>(() => list.items.value.map(toLostItemRecord))

  return {
    reports,
    waitingCount: computed(() => reports.value.filter((item) => item.status === 'pending').length),
    ...pagedListState(list),
  }
}
