<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  ConfirmDialog,
  formatBpsAsPercent,
  formatCentavos,
  formatTimestamp,
  LoadErrorBanner,
  StatusBadge,
  ToastBanner,
  useSafeBack,
  useSafeRouteParam,
  useToast,
} from '@/shared'
import {
  CASH_OUTCOME_LABELS,
  cashOutcomeTone,
  SETTLEMENT_STATE_LABELS,
  settlementStateTone,
  useSettlement,
  useSettlements,
  type SettlementResolution,
} from '@/features/payments'

const routeId = useSafeRouteParam('id')
const goBack = useSafeBack('/payments/settlements')
const settlementId = computed(() => {
  const match = /^(?:STL-)?(\d+)$/i.exec(routeId.value ?? '')
  return match ? Number(match[1]) : null
})
const { record, loading, loaded, error, notFound, refresh, resolveSettlement } =
  useSettlement(settlementId)
const { refresh: refreshSettlements } = useSettlements()

const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')
const pendingResolution = ref<SettlementResolution | null>(null)
const resolutionNote = ref('')
const submitting = ref(false)

const dialogOpen = computed({
  get: () => pendingResolution.value !== null,
  set: (open: boolean) => {
    if (!open) pendingResolution.value = null
  },
})

function openResolution(resolution: SettlementResolution) {
  resolutionNote.value = ''
  pendingResolution.value = resolution
}

async function submitResolution() {
  const resolution = pendingResolution.value
  if (!record.value || !resolution || submitting.value) return
  submitting.value = true
  try {
    const result = await resolveSettlement(resolution, resolutionNote.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    pendingResolution.value = null
    resolutionNote.value = ''
    void refreshSettlements()
    showToast(resolution === 'waived' ? 'Unpaid fare waived.' : 'Marked as paid.')
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-5 max-w-5xl">
    <button
      type="button"
      class="inline-flex h-8 items-center gap-1.5 text-xs font-medium text-neutral-600 hover:text-neutral-900 cursor-pointer"
      @click="goBack"
    >
      <Icon icon="lucide:arrow-left" class="text-sm" aria-hidden="true" />
      <span>Back</span>
    </button>

    <div
      v-if="loading && !loaded"
      role="status"
      class="surface-card p-6 space-y-4"
      aria-busy="true"
    >
      <span class="sr-only">Loading settlement…</span>
      <div class="h-6 w-48 rounded bg-neutral-100" aria-hidden="true" />
      <div class="grid grid-cols-1 md:grid-cols-2 gap-4" aria-hidden="true">
        <div class="h-28 rounded-lg bg-neutral-50" />
        <div class="h-28 rounded-lg bg-neutral-50" />
      </div>
    </div>

    <div v-else-if="notFound" class="surface-card p-8 text-center space-y-3">
      <h1 class="text-lg font-semibold text-neutral-950">Settlement Not Found</h1>
      <p class="text-xs text-neutral-500">This settlement does not exist.</p>
      <button
        type="button"
        class="h-8 px-4 rounded-lg bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 cursor-pointer press"
        @click="goBack"
      >
        Back to Settlements
      </button>
    </div>

    <LoadErrorBanner v-else-if="!record" :message="error" :retrying="loading" @retry="refresh()" />

    <template v-else>
      <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <div class="flex flex-wrap items-center gap-2.5">
            <h1 class="text-2xl font-semibold tracking-tight text-neutral-950">
              Settlement {{ record.id }}
            </h1>
            <StatusBadge
              v-if="record.state !== 'settled'"
              :label="SETTLEMENT_STATE_LABELS[record.state]"
              :tone="settlementStateTone(record.state)"
            />
          </div>
          <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500 mt-1">
            <span class="font-mono text-neutral-700">{{ record.tripId }}</span>
            <span v-if="record.routeSummary">{{ record.routeSummary }}</span>
            <span v-if="record.completedAt"
              >Completed {{ formatTimestamp(record.completedAt) }}</span
            >
          </div>
        </div>

        <div class="text-start sm:text-end">
          <div class="text-xs text-neutral-500">Trip Fare</div>
          <div class="text-2xl font-semibold tabular-nums text-neutral-950">
            {{ formatCentavos(record.grossFareCentavos) }}
          </div>
        </div>
      </div>

      <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
      <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

      <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div class="surface-card p-5 space-y-3">
          <h2 class="text-sm font-semibold text-neutral-900">Driver &amp; Rider</h2>
          <div class="text-xs space-y-1.5">
            <div class="font-semibold text-neutral-900 text-sm">{{ record.driverName }}</div>
            <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-neutral-500">
              <span class="font-mono">{{ record.driverId }}</span>
              <span v-if="record.driverPhone" class="tabular-nums">{{ record.driverPhone }}</span>
              <span v-if="record.plateNumber" class="font-mono"
                >Plate {{ record.plateNumber }}</span
              >
            </div>
            <div class="pt-2.5 border-t border-neutral-100 text-neutral-600">
              <span class="font-medium text-neutral-800">Rider:</span>
              {{ record.passengerName }}
              <template v-if="record.passengerPhone"> ({{ record.passengerPhone }})</template>
            </div>
          </div>
        </div>

        <div class="surface-card p-5 space-y-3">
          <div class="flex items-center justify-between gap-2">
            <h2 class="text-sm font-semibold text-neutral-900">Cash &amp; Commission</h2>
            <StatusBadge
              v-if="record.cashOutcome !== 'paid'"
              :label="CASH_OUTCOME_LABELS[record.cashOutcome]"
              :tone="cashOutcomeTone(record.cashOutcome)"
            />
            <span v-else class="text-xs text-neutral-500">Paid</span>
          </div>
          <div class="detail-grid text-xs">
            <div>
              <div class="text-neutral-500">Cash Received</div>
              <div class="font-semibold tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.cashReceivedCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">Change Given</div>
              <div class="font-medium tabular-nums text-neutral-700 mt-0.5">
                {{ formatCentavos(record.cashChangeCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">
                Commission ({{ formatBpsAsPercent(record.commissionBps) }})
              </div>
              <div class="font-medium tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.commissionCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">Driver Payout</div>
              <div class="font-medium tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.driverPayoutCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">Unpaid</div>
              <div class="font-semibold tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.shortfallCentavos) }}
              </div>
            </div>
            <div v-if="record.settledAt">
              <div class="text-neutral-500">Paid At</div>
              <div class="font-medium text-neutral-700 mt-0.5">
                {{ formatTimestamp(record.settledAt) }}
              </div>
            </div>
          </div>
        </div>
      </div>

      <div class="surface-card p-5 space-y-4 text-xs">
        <h2 class="text-sm font-semibold text-neutral-900">Decision</h2>

        <p v-if="record.state === 'settled'" class="text-neutral-600">
          The driver confirmed full cash payment.
        </p>
        <p v-else-if="record.state === 'cancelled'" class="text-neutral-600">
          This trip was cancelled, so no fare was due.
        </p>
        <p v-else-if="record.state === 'needs_review'" class="text-neutral-600">
          Payment was not confirmed for this completed trip. Mark it paid once cash is confirmed, or
          waive the unpaid fare.
        </p>

        <div
          v-if="record.resolutionNote"
          class="p-3 bg-neutral-50 text-neutral-700 rounded-lg space-y-1"
        >
          <div>
            <span class="font-semibold text-neutral-900">
              {{ SETTLEMENT_STATE_LABELS[record.state] }}:
            </span>
            {{ record.resolutionNote }}
          </div>
          <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
            <span v-if="record.reviewerName">{{ record.reviewerName }}</span>
            <span v-if="record.reviewedAt">{{ formatTimestamp(record.reviewedAt) }}</span>
          </div>
        </div>

        <div
          v-if="
            record.state === 'needs_review' ||
            record.state === 'reconciled' ||
            record.state === 'waived'
          "
          class="pt-3 border-t border-neutral-100 flex flex-wrap items-center justify-end gap-2"
        >
          <button
            v-if="record.state !== 'waived'"
            type="button"
            class="h-8 px-3.5 rounded-lg border border-neutral-200 bg-white text-neutral-700 font-medium hover:bg-neutral-50 cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
            :disabled="submitting"
            @click="openResolution('waived')"
          >
            Waive Unpaid Fare
          </button>
          <button
            v-if="record.state !== 'reconciled'"
            type="button"
            class="h-8 px-4 rounded-lg bg-neutral-900 text-white font-semibold hover:bg-neutral-800 cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
            :disabled="submitting"
            @click="openResolution('reconciled')"
          >
            Mark as Paid
          </button>
        </div>
      </div>

      <ConfirmDialog
        v-model:open="dialogOpen"
        v-model:reason="resolutionNote"
        :submitting="submitting"
        :close-on-confirm="false"
        :title="pendingResolution === 'waived' ? `Waive ${record.id}` : `Mark ${record.id} as Paid`"
        :description="
          pendingResolution === 'waived'
            ? 'Record that the unpaid fare will not be collected.'
            : 'Record that the full fare was collected in cash.'
        "
        :confirm-label="pendingResolution === 'waived' ? 'Waive' : 'Mark as Paid'"
        :submitting-label="pendingResolution === 'waived' ? 'Waiving…' : 'Saving…'"
        :tone="pendingResolution === 'waived' ? 'rose' : 'neutral'"
        :require-reason="true"
        reason-label="Note"
        :reason-placeholder="
          pendingResolution === 'waived'
            ? 'Rider paid less after a route change.'
            : 'Driver showed the cash at the office.'
        "
        @confirm="submitResolution"
      />
    </template>
  </div>
</template>
