import { computed, type Ref } from 'vue'
import { fetchDriverEarnings } from '@/features/payments/data/payments-api'
import { toDriverEarningsRecord } from '@/features/payments/domain/payment-records'
import type { DriverEarningsRecord } from '@/features/payments/types'
import { pagedListState, usePagedList } from '@/shared'

export const PAYMENTS_REFRESH_MS = 30_000

export interface DriverEarningsOptions {
  search?: Ref<string>
}

export function useDriverEarnings(options: DriverEarningsOptions = {}) {
  const list = usePagedList(fetchDriverEarnings, {
    sharedKey: 'driver-earnings',
    idOf: (row) => row.driver_id,
    search: options.search,
    intervalMs: PAYMENTS_REFRESH_MS,
    fallbackError: 'Unable to load driver earnings. Check your connection and try again.',
  })
  const earnings = computed<DriverEarningsRecord[]>(() =>
    list.items.value.map(toDriverEarningsRecord),
  )
  return { earnings, ...pagedListState(list) }
}
