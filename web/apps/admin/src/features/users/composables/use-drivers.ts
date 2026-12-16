import { computed } from 'vue'
import { fetchDrivers, reactivateAccount, suspendAccount } from '@/features/users/data/accounts-api'
import { toDriverRecord } from '@/features/users/domain/accounts'
import type { DriverRecord } from '@/features/users/types'
import { actionFailure, attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'

export const ACCOUNTS_REFRESH_MS = 30_000

type AccountActionResult = ActionResult<{ message: string }>

export function useDrivers() {
  const resource = useSharedLiveResource('drivers', fetchDrivers, {
    intervalMs: ACCOUNTS_REFRESH_MS,
    fallbackError: 'Unable to load drivers. Check your connection and try again.',
  })
  const drivers = computed<DriverRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toDriverRecord),
  )

  async function suspendDriver(driver: DriverRecord, reason: string): Promise<AccountActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return actionFailure('Add a reason for the suspension.')
    const attempt = await attemptAction(
      () => suspendAccount('drivers', driver.driverId, trimmed),
      'Unable to suspend this driver. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${driver.name} is suspended and signed out.` }
  }

  async function reactivateDriver(driver: DriverRecord): Promise<AccountActionResult> {
    const attempt = await attemptAction(
      () => reactivateAccount('drivers', driver.driverId),
      'Unable to reactivate this driver. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${driver.name} can sign in again.` }
  }

  return {
    drivers,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    suspendDriver,
    reactivateDriver,
  }
}
