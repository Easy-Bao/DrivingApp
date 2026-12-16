import { computed, type Ref } from 'vue'
import { fetchRiders, reactivateAccount, suspendAccount } from '@/features/users/data/accounts-api'
import { toRiderRecord } from '@/features/users/domain/accounts'
import type { RiderRecord } from '@/features/users/types'
import { actionFailure, attemptAction, usePagedList, type ActionResult } from '@/shared'
import { ACCOUNTS_REFRESH_MS } from '@/features/users/composables/use-drivers'

type AccountActionResult = ActionResult<{ message: string }>

export interface RiderListOptions {
  search?: Ref<string>
}

export function useRiders(options: RiderListOptions = {}) {
  const list = usePagedList(fetchRiders, {
    sharedKey: 'riders',
    idOf: (rider) => rider.id,
    search: options.search,
    intervalMs: ACCOUNTS_REFRESH_MS,
    fallbackError: 'Unable to load riders. Check your connection and try again.',
  })
  const riders = computed<RiderRecord[]>(() => list.items.value.map(toRiderRecord))

  async function suspendRider(rider: RiderRecord, reason: string): Promise<AccountActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return actionFailure('Add a reason for the suspension.')
    const attempt = await attemptAction(
      () => suspendAccount('riders', rider.riderId, trimmed),
      'Unable to suspend this rider. Try again.',
    )
    if (!attempt.ok) return attempt
    await list.refresh()
    return { ok: true, message: `${rider.name} is suspended and signed out.` }
  }

  async function reactivateRider(rider: RiderRecord): Promise<AccountActionResult> {
    const attempt = await attemptAction(
      () => reactivateAccount('riders', rider.riderId),
      'Unable to reinstate this rider. Try again.',
    )
    if (!attempt.ok) return attempt
    await list.refresh()
    return { ok: true, message: `${rider.name} can book rides again.` }
  }

  return {
    riders,
    hasMore: list.hasMore,
    canLoadMore: list.canLoadMore,
    loadingMore: list.loadingMore,
    loadMoreError: list.loadMoreError,
    searching: list.searching,
    loaded: list.loaded,
    loading: list.loading,
    error: list.error,
    refresh: list.refresh,
    loadMore: list.loadMore,
    suspendRider,
    reactivateRider,
  }
}
