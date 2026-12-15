import { computed } from 'vue'
import { useAuditLogs } from '@/features/settings'
import { fetchRiders, reactivateAccount, suspendAccount } from '@/features/users/data/accounts-api'
import { toRiderRecord } from '@/features/users/domain/accounts'
import type { RiderRecord, UserActionResult } from '@/features/users/types'
import { describeLoadError, useSharedLiveResource } from '@/shared'
import { ACCOUNTS_REFRESH_MS } from '@/features/users/composables/use-drivers'

export function useRiders() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('riders', fetchRiders, {
    intervalMs: ACCOUNTS_REFRESH_MS,
    fallbackError: 'Unable to load riders. Check your connection and try again.',
  })
  const riders = computed<RiderRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toRiderRecord),
  )

  async function suspendRider(rider: RiderRecord, reason: string): Promise<UserActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return { ok: false, error: 'Add a reason for the suspension.' }
    try {
      await suspendAccount('riders', rider.riderId, trimmed)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to suspend this rider. Try again.'),
      }
    }
    appendAuditLog({
      action: 'RIDER_SUSPENDED',
      targetEntity: `${rider.id} · ${rider.name}`,
      payload: { reason: trimmed },
      severity: 'Warning',
    })
    await resource.refresh()
    return { ok: true, message: `${rider.name} is suspended and signed out.` }
  }

  async function reinstateRider(rider: RiderRecord): Promise<UserActionResult> {
    try {
      await reactivateAccount('riders', rider.riderId)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to reinstate this rider. Try again.'),
      }
    }
    appendAuditLog({
      action: 'RIDER_REINSTATED',
      targetEntity: `${rider.id} · ${rider.name}`,
      payload: { standing: 'Active' },
      severity: 'Info',
    })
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
    reinstateRider,
  }
}
