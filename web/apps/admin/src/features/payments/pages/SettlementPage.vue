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
  <div class="space-y-6">
    <button
      type="button"
      class="inline-flex min-h-8 items-center gap-1.5 text-xs font-semibold text-neutral-700 hover:text-neutral-900 cursor-pointer"
      @click="goBack"
    >
      <Icon icon="lucide:arrow-left" class="text-sm" aria-hidden="true" />
      <span>Back</span>
    </button>

    <div
      v-if="loading && !loaded"
      role="status"
      class="bg-white border border-neutral-200 p-8 text-center text-xs text-neutral-500 rounded-xl shadow-card"
      aria-busy="true"
    >
      Loading settlement…
    </div>

    <div
      v-else-if="notFound"
      class="bg-white border border-neutral-200 p-8 text-center space-y-3 rounded-xl shadow-card"
    >
      <h1 class="text-lg font-bold text-neutral-900">Settlement Not Found</h1>
      <p class="text-xs text-neutral-500">This settlement does not exist.</p>
      <button
        type="button"
        class="px-4 py-2 rounded-lg bg-neutral-900 text-white text-xs font-medium hover:bg-neutral-800 cursor-pointer press"
        @click="goBack"
      >
        Back to Settlements
      </button>
    </div>

    <LoadErrorBanner v-else-if="!record" :message="error" :retrying="loading" @retry="refresh()" />

    <template v-else>
      <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <div class="flex flex-wrap items-center gap-3">
            <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
              Settlement {{ record.id }}
            </h1>
            <StatusBadge
              :label="SETTLEMENT_STATE_LABELS[record.state]"
              :tone="settlementStateTone(record.state)"
            />
          </div>
          <p class="text-sm text-neutral-500 mt-1">
            Trip {{ record.tripId }}
            <template v-if="record.routeSummary"> · {{ record.routeSummary }}</template>
            <template v-if="record.completedAt">
              · Completed {{ formatTimestamp(record.completedAt) }}
            </template>
          </p>
        </div>

        <div class="text-start sm:text-end">
          <div class="text-[11px] font-semibold uppercase tracking-wider text-neutral-500">
            Trip Fare
          </div>
          <div class="text-2xl font-bold font-mono tabular-nums text-neutral-900">
            {{ formatCentavos(record.grossFareCentavos) }}
          </div>
        </div>
      </div>

      <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
      <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

      <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div class="bg-white border border-neutral-200 p-5 space-y-3 rounded-xl shadow-card">
          <h2 class="text-sm font-semibold text-neutral-900">Driver &amp; Rider</h2>
          <div class="text-xs space-y-1.5">
            <div class="font-bold text-neutral-900 text-sm">{{ record.driverName }}</div>
            <div class="text-neutral-500 font-mono">
              {{
                [
                  record.driverId,
                  record.driverPhone,
                  record.plateNumber && `Plate ${record.plateNumber}`,
                ]
                  .filter(Boolean)
                  .join(' · ')
              }}
            </div>
            <div class="pt-2 border-t border-neutral-100 text-neutral-600">
              <span class="font-semibold text-neutral-800">Rider:</span>
              {{ record.passengerName }}
              <template v-if="record.passengerPhone">({{ record.passengerPhone }})</template>
            </div>
          </div>
        </div>

        <div class="bg-white border border-neutral-200 p-5 space-y-3 rounded-xl shadow-card">
          <div class="flex items-center justify-between gap-2">
            <h2 class="text-sm font-semibold text-neutral-900">Cash &amp; Commission</h2>
            <StatusBadge
              :label="CASH_OUTCOME_LABELS[record.cashOutcome]"
              :tone="cashOutcomeTone(record.cashOutcome)"
            />
          </div>
          <div class="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
            <div>
              <div class="text-neutral-500">Cash Received</div>
              <div class="font-mono font-bold tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.cashReceivedCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">Change Given</div>
              <div class="font-mono font-semibold tabular-nums text-neutral-700 mt-0.5">
                {{ formatCentavos(record.cashChangeCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">
                Commission ({{ formatBpsAsPercent(record.commissionBps) }})
              </div>
              <div class="font-mono font-semibold tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.commissionCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">Driver Payout</div>
              <div class="font-mono font-semibold tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.driverPayoutCentavos) }}
              </div>
            </div>
            <div>
              <div class="text-neutral-500">Unpaid</div>
              <div class="font-mono font-bold tabular-nums text-neutral-900 mt-0.5">
                {{ formatCentavos(record.shortfallCentavos) }}
              </div>
            </div>
            <div v-if="record.settledAt">
              <div class="text-neutral-500">Paid At</div>
              <div class="font-semibold text-neutral-700 mt-0.5">
                {{ formatTimestamp(record.settledAt) }}
              </div>
            </div>
          </div>
        </div>
      </div>

      <div class="bg-white border border-neutral-200 p-5 space-y-4 text-xs rounded-xl shadow-card">
        <h2 class="text-sm font-semibold text-neutral-900">Decision</h2>

        <p v-if="record.state === 'settled'" class="text-neutral-600">
          The driver confirmed full cash payment. Nothing to review.
        </p>
        <p v-else-if="record.state === 'cancelled'" class="text-neutral-600">
          This trip was cancelled, so no fare was due.
        </p>
        <p v-else-if="record.state === 'needs_review'" class="text-neutral-600">
          Payment was not confirmed for this completed trip. Mark it paid once the cash is
          confirmed, or waive the unpaid fare.
        </p>

        <div
          v-if="record.resolutionNote"
          class="p-3 bg-neutral-50 border border-neutral-200 text-neutral-700 rounded-lg space-y-1"
        >
          <div>
            <span class="font-semibold text-neutral-900">
              {{ SETTLEMENT_STATE_LABELS[record.state] }}:
            </span>
            {{ record.resolutionNote }}
          </div>
          <div class="text-[11px] text-neutral-500">
            {{
              [record.reviewerName, formatTimestamp(record.reviewedAt)].filter(Boolean).join(' · ')
            }}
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
            class="px-4 py-2 rounded-lg border border-neutral-300 bg-white text-neutral-800 font-semibold hover:bg-neutral-50 cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
            :disabled="submitting"
            @click="openResolution('waived')"
          >
            Waive Unpaid Fare
          </button>
          <button
            v-if="record.state !== 'reconciled'"
            type="button"
            class="px-4 py-2 rounded-lg bg-neutral-900 text-white font-semibold hover:bg-neutral-800 cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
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
            ? 'e.g., Rider paid less after a route change.'
            : 'e.g., Driver showed the cash at the office.'
        "
        @confirm="submitResolution"
      />
    </template>
  </div>
</template>
