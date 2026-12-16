import { computed } from 'vue'
import { fetchRiders, reactivateAccount, suspendAccount } from '@/features/users/data/accounts-api'
import { toRiderRecord } from '@/features/users/domain/accounts'
import type { RiderRecord } from '@/features/users/types'
import { actionFailure, attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'
import { ACCOUNTS_REFRESH_MS } from '@/features/users/composables/use-drivers'

type AccountActionResult = ActionResult<{ message: string }>

export function useRiders() {
  const resource = useSharedLiveResource('riders', fetchRiders, {
    intervalMs: ACCOUNTS_REFRESH_MS,
    fallbackError: 'Unable to load riders. Check your connection and try again.',
  })
  const riders = computed<RiderRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toRiderRecord),
  )

  async function suspendRider(rider: RiderRecord, reason: string): Promise<AccountActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return actionFailure('Add a reason for the suspension.')
    const attempt = await attemptAction(
      () => suspendAccount('riders', rider.riderId, trimmed),
      'Unable to suspend this rider. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${rider.name} is suspended and signed out.` }
  }

  async function reactivateRider(rider: RiderRecord): Promise<AccountActionResult> {
    const attempt = await attemptAction(
      () => reactivateAccount('riders', rider.riderId),
      'Unable to reinstate this rider. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${rider.name} can book rides again.` }
  }

  return {
    riders,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    suspendRider,
    reactivateRider,
  }
}
