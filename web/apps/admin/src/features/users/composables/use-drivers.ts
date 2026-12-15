import { computed } from 'vue'
import { useAuditLogs } from '@/features/settings'
import { fetchDrivers, reactivateAccount, suspendAccount } from '@/features/users/data/accounts-api'
import { toDriverRecord } from '@/features/users/domain/accounts'
import type { DriverRecord, UserActionResult } from '@/features/users/types'
import { describeLoadError, useSharedLiveResource } from '@/shared'

export const ACCOUNTS_REFRESH_MS = 30_000

export function useDrivers() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('drivers', fetchDrivers, {
    intervalMs: ACCOUNTS_REFRESH_MS,
    fallbackError: 'Unable to load drivers. Check your connection and try again.',
  })
  const drivers = computed<DriverRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toDriverRecord),
  )

  async function suspendDriver(driver: DriverRecord, reason: string): Promise<UserActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return { ok: false, error: 'Add a reason for the suspension.' }
    try {
      await suspendAccount('drivers', driver.driverId, trimmed)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to suspend this driver. Try again.'),
      }
    }
    appendAuditLog({
      action: 'DRIVER_SUSPENDED',
      targetEntity: `${driver.id} · ${driver.name}`,
      payload: { reason: trimmed },
      severity: 'Warning',
    })
    await resource.refresh()
    return { ok: true, message: `${driver.name} is suspended and signed out.` }
  }

  async function reactivateDriver(driver: DriverRecord): Promise<UserActionResult> {
    try {
      await reactivateAccount('drivers', driver.driverId)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to reactivate this driver. Try again.'),
      }
    }
    appendAuditLog({
      action: 'DRIVER_REACTIVATED',
      targetEntity: `${driver.id} · ${driver.name}`,
      payload: { status: 'Active' },
      severity: 'Info',
    })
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
