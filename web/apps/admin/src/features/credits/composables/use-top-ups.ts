import { computed, onScopeDispose, ref, type Ref } from 'vue'
import { HttpClientError } from '@/core/http/http-client'
import {
  approveTopUp,
  fetchTopUpProof,
  fetchTopUps,
  rejectTopUp,
  type TopUpStatusFilter,
} from '@/features/credits/data/credits-api'
import { isReviewedTopUp, toTopUpRecord } from '@/features/credits/domain/top-up-records'
import type { TopUpRecord } from '@/features/credits/types'
import {
  actionFailure,
  describeError,
  pagedListState,
  refreshSharedLiveResources,
  usePagedList,
  useSharedLiveResource,
  type ActionResult,
} from '@/shared'

export const TOP_UPS_REFRESH_MS = 30_000
export const PENDING_TOP_UPS_CACHE_KEY = 'credits:pending-top-ups'

export interface TopUpListOptions {
  search: Ref<string>
  status: Ref<TopUpStatusFilter>
}

export type TopUpHistoryFilter = 'reviewed' | 'approved' | 'rejected'

export interface TopUpHistoryOptions {
  search: Ref<string>
  status: Ref<TopUpHistoryFilter>
}

export function usePendingTopUps() {
  const resource = useSharedLiveResource(
    PENDING_TOP_UPS_CACHE_KEY,
    () => fetchTopUps('pending', {}),
    {
      intervalMs: TOP_UPS_REFRESH_MS,
      fallbackError: 'Unable to load pending top-ups.',
    },
  )
  const pendingTopUps = computed<TopUpRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toTopUpRecord),
  )

  return {
    pendingTopUps,
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}

export function useTopUps(options: TopUpListOptions) {
  const list = usePagedList((request) => fetchTopUps(options.status.value, request), {
    sharedKey: 'credit-top-ups',
    idOf: (topUp) => topUp.id,
    search: options.search,
    deps: [options.status],
    intervalMs: TOP_UPS_REFRESH_MS,
    fallbackError: 'Unable to load top-ups. Check your connection and try again.',
  })
  const topUps = computed<TopUpRecord[]>(() => list.items.value.map(toTopUpRecord))

  async function refreshAll() {
    await Promise.all([list.refresh(), refreshSharedLiveResources([PENDING_TOP_UPS_CACHE_KEY])])
  }

  async function approve(
    target: TopUpRecord,
  ): Promise<ActionResult<{ message: string }> | { ok: false; error: string; conflict?: boolean }> {
    try {
      await approveTopUp(target.id)
    } catch (error) {
      const conflict = error instanceof HttpClientError && error.status === 409
      if (conflict) await refreshAll()
      return {
        ok: false,
        error: describeError(error, 'Unable to approve this top-up. Try again.'),
        conflict,
      }
    }
    await refreshAll()
    return {
      ok: true,
      message: `${target.reference} approved. ${target.amount} credits were added.`,
    }
  }

  async function reject(
    target: TopUpRecord,
    rawReason: string,
  ): Promise<ActionResult<{ message: string }> | { ok: false; error: string; conflict?: boolean }> {
    const reason = rawReason.trim()
    if (!reason) return actionFailure('Add a reason for the rejection.')
    try {
      await rejectTopUp(target.id, reason)
    } catch (error) {
      const conflict = error instanceof HttpClientError && error.status === 409
      if (conflict) await refreshAll()
      return {
        ok: false,
        error: describeError(error, 'Unable to reject this top-up. Try again.'),
        conflict,
      }
    }
    await refreshAll()
    return { ok: true, message: `${target.reference} rejected. The driver was told why.` }
  }

  return { topUps, ...pagedListState(list), approve, reject }
}

export function useTopUpHistory(options: TopUpHistoryOptions) {
  const apiStatus = computed<TopUpStatusFilter>(() =>
    options.status.value === 'reviewed' ? 'all' : options.status.value,
  )
  const list = usePagedList((request) => fetchTopUps(apiStatus.value, request), {
    sharedKey: 'credit-top-up-history',
    idOf: (topUp) => topUp.id,
    search: options.search,
    deps: [apiStatus],
    intervalMs: TOP_UPS_REFRESH_MS,
    fallbackError: 'Unable to load top-up history. Check your connection and try again.',
  })
  const topUps = computed<TopUpRecord[]>(() => {
    const records = list.items.value.map(toTopUpRecord)
    return options.status.value === 'reviewed' ? records.filter(isReviewedTopUp) : records
  })

  return { topUps, ...pagedListState(list) }
}

export function usePrivateImage(load: (id: number) => Promise<Blob>, failure: string) {
  const url = ref<string | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)
  let requestId = 0

  function release() {
    requestId += 1
    if (url.value) URL.revokeObjectURL(url.value)
    url.value = null
    loading.value = false
    error.value = null
  }

  async function open(id: number) {
    release()
    const current = requestId
    loading.value = true
    try {
      const blob = await load(id)
      if (current !== requestId) return
      url.value = URL.createObjectURL(blob)
    } catch (loadError) {
      if (current !== requestId) return
      error.value = describeError(loadError, failure)
    } finally {
      if (current === requestId) loading.value = false
    }
  }

  onScopeDispose(release)

  return { url, loading, error, open, release }
}

export function useTopUpProof() {
  return usePrivateImage(fetchTopUpProof, 'Unable to open this screenshot. Try again.')
}
