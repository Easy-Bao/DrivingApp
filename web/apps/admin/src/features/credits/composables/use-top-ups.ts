import { computed, onScopeDispose, ref, type Ref } from 'vue'
import {
  approveTopUp,
  fetchTopUpProof,
  fetchTopUps,
  rejectTopUp,
  type TopUpStatusFilter,
} from '@/features/credits/data/credits-api'
import { toTopUpRecord } from '@/features/credits/domain/top-up-records'
import type { TopUpRecord } from '@/features/credits/types'
import {
  actionFailure,
  attemptAction,
  pagedListState,
  usePagedList,
  type ActionResult,
} from '@/shared'

export const TOP_UPS_REFRESH_MS = 30_000

export interface TopUpListOptions {
  search: Ref<string>
  status: Ref<TopUpStatusFilter>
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

  async function approve(target: TopUpRecord): Promise<ActionResult<{ message: string }>> {
    const attempt = await attemptAction(
      () => approveTopUp(target.id),
      'Unable to approve this top-up. Try again.',
    )
    if (!attempt.ok) return attempt
    await list.refresh()
    return {
      ok: true,
      message: `${target.reference} approved. ${target.amount} credits were added.`,
    }
  }

  async function reject(
    target: TopUpRecord,
    rawReason: string,
  ): Promise<ActionResult<{ message: string }>> {
    const reason = rawReason.trim()
    if (!reason) return actionFailure('Add a reason for the rejection.')
    const attempt = await attemptAction(
      () => rejectTopUp(target.id, reason),
      'Unable to reject this top-up. Try again.',
    )
    if (!attempt.ok) return attempt
    await list.refresh()
    return { ok: true, message: `${target.reference} rejected. The driver was told why.` }
  }

  return { topUps, ...pagedListState(list), approve, reject }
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
    } catch {
      if (current !== requestId) return
      error.value = failure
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
