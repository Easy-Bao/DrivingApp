import { computed } from 'vue'
import {
  fetchOperators,
  reactivateAccount,
  suspendAccount,
} from '@/features/users/data/accounts-api'
import { toOperatorRecord } from '@/features/users/domain/accounts'
import type { OperatorRecord, UserActionResult } from '@/features/users/types'
import { describeLoadError, useSharedLiveResource } from '@/shared'
import { ACCOUNTS_REFRESH_MS } from '@/features/users/composables/use-drivers'

export function useOperators() {
  const resource = useSharedLiveResource('operators', fetchOperators, {
    intervalMs: ACCOUNTS_REFRESH_MS,
    fallbackError: 'Unable to load operators. Check your connection and try again.',
  })
  const operators = computed<OperatorRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toOperatorRecord),
  )

  async function suspendOperator(
    operator: OperatorRecord,
    reason: string,
  ): Promise<UserActionResult> {
    if (operator.isYou) return { ok: false, error: 'You cannot suspend your own account.' }
    const trimmed = reason.trim()
    if (!trimmed) return { ok: false, error: 'Add a reason for the suspension.' }
    try {
      await suspendAccount('operators', operator.operatorId, trimmed)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to suspend this operator. Try again.'),
      }
    }
    await resource.refresh()
    return { ok: true, message: `${operator.name} is suspended and signed out.` }
  }

  async function reactivateOperator(operator: OperatorRecord): Promise<UserActionResult> {
    try {
      await reactivateAccount('operators', operator.operatorId)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to reactivate this operator. Try again.'),
      }
    }
    await resource.refresh()
    return { ok: true, message: `${operator.name} can sign in again.` }
  }

  return {
    operators,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    suspendOperator,
    reactivateOperator,
  }
}
