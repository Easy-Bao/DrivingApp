import { computed } from 'vue'
import {
  createOperator,
  fetchOperators,
  reactivateAccount,
  suspendAccount,
  type NewOperatorPayload,
} from '@/features/users/data/accounts-api'
import { toNewOperatorPayload, toOperatorRecord } from '@/features/users/domain/accounts'
import type { OperatorRecord } from '@/features/users/types'
import { actionFailure, attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'
import { ACCOUNTS_REFRESH_MS } from '@/features/users/composables/use-drivers'

type AccountActionResult = ActionResult<{ message: string }>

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
  ): Promise<AccountActionResult> {
    if (operator.isYou) return actionFailure('You cannot suspend your own account.')
    const trimmed = reason.trim()
    if (!trimmed) return actionFailure('Add a reason for the suspension.')
    const attempt = await attemptAction(
      () => suspendAccount('operators', operator.operatorId, trimmed),
      'Unable to suspend this operator. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${operator.name} is suspended and signed out.` }
  }

  async function reactivateOperator(operator: OperatorRecord): Promise<AccountActionResult> {
    const attempt = await attemptAction(
      () => reactivateAccount('operators', operator.operatorId),
      'Unable to reactivate this operator. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${operator.name} can sign in again.` }
  }

  async function addOperator(input: NewOperatorPayload): Promise<AccountActionResult> {
    const checked = toNewOperatorPayload(input)
    if (!checked.ok) return actionFailure(checked.error)
    const attempt = await attemptAction(
      () => createOperator(checked.payload),
      'Unable to add this operator. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    return { ok: true, message: `${checked.payload.name} can now sign in to the console.` }
  }

  return {
    operators,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    addOperator,
    suspendOperator,
    reactivateOperator,
  }
}
