import { computed, ref, watch, type Ref } from 'vue'
import { HttpClientError } from '@/core/http/http-client'
import { useAuditLogs } from '@/features/settings'
import {
  fetchSettlement,
  fetchSettlements,
  submitSettlementResolution,
} from '@/features/payments/data/payments-api'
import { toSettlementRecord } from '@/features/payments/domain/payment-records'
import type {
  CashOutcome,
  PaymentActionResult,
  SettlementRecord,
  SettlementResolution,
  SettlementState,
} from '@/features/payments/types'
import { describeLoadError, useSharedLiveResource, type BadgeTone } from '@/shared'

export const PAYMENTS_REFRESH_MS = 30_000

export function cashOutcomeTone(outcome: CashOutcome): BadgeTone {
  if (outcome === 'paid') return 'success'
  if (outcome === 'partial' || outcome === 'unpaid') return 'warning'
  return 'danger'
}

export function settlementStateTone(state: SettlementState): BadgeTone {
  if (state === 'settled' || state === 'reconciled') return 'success'
  if (state === 'needs_review') return 'warning'
  return 'neutral'
}

async function resolveSettlementRecord(
  target: SettlementRecord,
  resolution: SettlementResolution,
  rawNote: string,
  appendAuditLog: ReturnType<typeof useAuditLogs>['appendAuditLog'],
): Promise<PaymentActionResult> {
  const note = rawNote.trim()
  if (!note) return { ok: false, error: 'Add a note explaining the decision.' }
  try {
    await submitSettlementResolution(target.settlementId, resolution, note)
  } catch (error) {
    return { ok: false, error: describeLoadError(error, 'Unable to save the decision. Try again.') }
  }
  appendAuditLog({
    action: resolution === 'waived' ? 'SETTLEMENT_WAIVED' : 'SETTLEMENT_RECONCILED',
    targetEntity: `${target.id} (${target.tripId})`,
    severity: resolution === 'waived' ? 'Warning' : 'Info',
    payload: { resolution, note, shortfallCentavos: target.shortfallCentavos },
  })
  return { ok: true }
}

export function useSettlements() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('settlements', fetchSettlements, {
    intervalMs: PAYMENTS_REFRESH_MS,
    fallbackError: 'Unable to load settlements. Check your connection and try again.',
  })
  const settlements = computed<SettlementRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toSettlementRecord),
  )
  const pendingSettlements = computed(() =>
    settlements.value.filter((record) => record.state === 'needs_review'),
  )

  async function resolveSettlement(
    target: SettlementRecord,
    resolution: SettlementResolution,
    note: string,
  ): Promise<PaymentActionResult> {
    const result = await resolveSettlementRecord(target, resolution, note, appendAuditLog)
    if (result.ok) await resource.refresh()
    return result
  }

  return {
    settlements,
    pendingSettlements,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    resolveSettlement,
  }
}

export function useSettlement(settlementId: Ref<number | null>) {
  const { appendAuditLog } = useAuditLogs()
  const record = ref<SettlementRecord | null>(null)
  const loading = ref(false)
  const loaded = ref(false)
  const error = ref('')
  const notFound = ref(false)
  let requestId = 0

  async function load(id: number) {
    const current = ++requestId
    loading.value = true
    error.value = ''
    try {
      const payload = await fetchSettlement(id)
      if (current !== requestId) return
      record.value = toSettlementRecord(payload)
      notFound.value = false
    } catch (loadError) {
      if (current !== requestId) return
      if (loadError instanceof HttpClientError && loadError.status === 404) {
        record.value = null
        notFound.value = true
      } else {
        error.value = describeLoadError(loadError, 'Unable to load this settlement.')
      }
    } finally {
      if (current === requestId) {
        loading.value = false
        loaded.value = true
      }
    }
  }

  watch(
    settlementId,
    (id) => {
      record.value = null
      loaded.value = false
      notFound.value = false
      if (id === null) {
        requestId += 1
        loading.value = false
        loaded.value = true
        notFound.value = true
        return
      }
      void load(id)
    },
    { immediate: true },
  )

  async function resolve(resolution: SettlementResolution, note: string) {
    if (!record.value) return { ok: false, error: 'This settlement was not found.' }
    const result = await resolveSettlementRecord(record.value, resolution, note, appendAuditLog)
    if (result.ok && settlementId.value !== null) await load(settlementId.value)
    return result
  }

  return {
    record,
    loading,
    loaded,
    error,
    notFound,
    reload: () => (settlementId.value !== null ? load(settlementId.value) : Promise.resolve()),
    resolve,
  }
}
