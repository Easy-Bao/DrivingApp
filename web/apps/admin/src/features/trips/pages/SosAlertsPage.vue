<script setup lang="ts">
import { computed, ref } from 'vue'
import { SosLocationModal, useSosAlerts, type SosIncident } from '@/features/trips'
import {
  BookingIdCell,
  ConfirmDialog,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SegmentedToggle,
  StatusBadge,
  ToastBanner,
  formatTimestamp,
  useToast,
  useUrlQuery,
} from '@/shared'

const {
  alerts,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
  loaded,
  loading,
  error,
  refresh,
  activeAlertsCount,
  resolvedAlertsCount,
  resolveAlert,
} = useSosAlerts()

const statusFilter = useUrlQuery<'all' | 'Active' | 'Resolved'>('status', 'Active', (raw) =>
  raw === 'all' || raw === 'Active' || raw === 'Resolved' ? raw : 'Active',
)
const resolving = ref(false)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')
const resolvingAlert = ref<SosIncident | null>(null)
const resolveModalOpen = ref(false)
const resolutionNote = ref('')
const locationAlert = ref<SosIncident | null>(null)

const filterOptions = computed(
  () =>
    [
      { label: `All (${alerts.value.length})`, value: 'all' },
      { label: `Active (${activeAlertsCount.value})`, value: 'Active' },
      { label: `Resolved (${resolvedAlertsCount.value})`, value: 'Resolved' },
    ] as const,
)

const filteredAlerts = computed(() => {
  if (statusFilter.value === 'all') return alerts.value
  return alerts.value.filter((alert) => alert.status === statusFilter.value)
})

function telLink(phone: string): string {
  return `tel:${phone.replace(/[^+\d]/g, '')}`
}

const openResolveDialog = (alert: SosIncident) => {
  resolvingAlert.value = alert
  resolutionNote.value = ''
  resolveModalOpen.value = true
}

const confirmResolution = async () => {
  if (!resolvingAlert.value || resolving.value) return
  const target = resolvingAlert.value
  const targetId = target.id
  resolving.value = true
  try {
    const result = await resolveAlert(target, resolutionNote.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(`${targetId} resolved.`, 'success')
    resolveModalOpen.value = false
    resolvingAlert.value = null
    resolutionNote.value = ''
  } finally {
    resolving.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="SOS Alerts">
      <template #actions>
        <SegmentedToggle
          v-model="statusFilter"
          aria-label="Filter SOS alerts by status"
          :options="filterOptions"
        />
      </template>
    </PageHeader>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="space-y-3" :aria-busy="loading && !loaded">
      <div
        v-if="!loaded && filteredAlerts.length === 0"
        role="status"
        class="surface-card p-5 space-y-3"
      >
        <span class="sr-only">Loading SOS alerts…</span>
        <div class="h-4 w-48 rounded bg-neutral-100" aria-hidden="true" />
        <div class="grid grid-cols-3 gap-4" aria-hidden="true">
          <div class="h-12 rounded bg-neutral-50" />
          <div class="h-12 rounded bg-neutral-50" />
          <div class="h-12 rounded bg-neutral-50" />
        </div>
      </div>

      <div
        v-else-if="filteredAlerts.length === 0"
        class="surface-card p-8 text-center text-xs text-neutral-500 space-y-2.5"
      >
        <p>
          {{
            statusFilter === 'Active'
              ? 'No active SOS alerts.'
              : 'No SOS alerts match the selected filter.'
          }}
        </p>
        <button
          v-if="statusFilter !== 'all' && alerts.length > 0"
          type="button"
          class="h-8 px-3 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-xs font-medium text-neutral-700 cursor-pointer press"
          @click="statusFilter = 'all'"
        >
          Show all alerts ({{ alerts.length }})
        </button>
      </div>

      <div
        v-for="alert in filteredAlerts"
        :key="alert.id"
        class="bg-white p-4 rounded-xl"
        :class="alert.status === 'Active' ? 'border border-rose-200' : 'border border-neutral-200'"
      >
        <div
          class="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between border-b border-neutral-100 pb-3 mb-3"
        >
          <div class="flex flex-wrap items-center gap-2.5">
            <span class="text-sm font-semibold text-neutral-900 font-mono">{{ alert.id }}</span>
            <StatusBadge
              :label="alert.severity"
              :tone="alert.severity === 'Critical' ? 'danger' : 'warning'"
            />
            <StatusBadge v-if="alert.status === 'Active'" label="Active" tone="danger" />
            <span v-else class="text-xs font-medium text-neutral-500">Resolved</span>
            <div class="inline-flex flex-wrap items-center gap-x-2 text-xs text-neutral-500">
              <BookingIdCell :booking-id="alert.tripId" label="Booking ID" />
              <span>{{ formatTimestamp(alert.timeTriggered) }}</span>
            </div>
          </div>

          <div class="grid grid-cols-2 sm:flex gap-2 shrink-0">
            <button type="button" class="row-action press" @click="locationAlert = alert">
              Location
            </button>
            <a v-if="alert.driverPhone" :href="telLink(alert.driverPhone)" class="row-action press">
              Call Driver
            </a>
            <a v-if="alert.riderPhone" :href="telLink(alert.riderPhone)" class="row-action press">
              Call Rider
            </a>
            <button
              v-if="alert.status === 'Active'"
              type="button"
              class="h-8 px-3 inline-flex items-center justify-center rounded-lg border border-neutral-900 bg-white text-neutral-900 text-xs font-semibold hover:bg-neutral-900 hover:text-white transition-colors cursor-pointer press"
              @click="openResolveDialog(alert)"
            >
              Resolve
            </button>
          </div>
        </div>

        <div class="grid gap-4 sm:grid-cols-[repeat(auto-fit,minmax(13rem,1fr))] text-xs">
          <div>
            <div class="text-[11px] font-medium text-neutral-500 mb-1">Reason</div>
            <div class="font-semibold text-neutral-900">{{ alert.reason }}</div>
            <div v-if="alert.details" class="text-neutral-700 mt-0.5">“{{ alert.details }}”</div>
            <div class="text-neutral-500 mt-0.5">Triggered by {{ alert.triggeredBy }}</div>
          </div>

          <div>
            <div class="text-[11px] font-medium text-neutral-500 mb-1">Trip</div>
            <div class="font-semibold text-neutral-900">{{ alert.corridor || alert.tripId }}</div>
            <div class="flex flex-wrap items-center gap-x-2 text-neutral-500 mt-0.5">
              <span>{{ alert.driverName }}</span>
              <span v-if="alert.driverPlate" class="font-mono">{{ alert.driverPlate }}</span>
            </div>
          </div>

          <div>
            <div class="text-[11px] font-medium text-neutral-500 mb-1">Contacts</div>
            <div class="text-neutral-700 tabular-nums">Driver: {{ alert.driverPhone || '—' }}</div>
            <div class="text-neutral-700 tabular-nums mt-0.5">
              Rider ({{ alert.riderName }}): {{ alert.riderPhone || '—' }}
            </div>
          </div>
        </div>

        <div
          v-if="alert.resolutionSummary"
          class="mt-3 bg-neutral-50 px-3 py-2 text-xs text-neutral-700 rounded-lg"
        >
          <span class="font-semibold text-neutral-900">
            Resolved by {{ alert.resolvedBy || 'an admin' }}
            <template v-if="alert.resolvedAt"> on {{ formatTimestamp(alert.resolvedAt) }}</template
            >:
          </span>
          {{ alert.resolutionSummary }}
        </div>
      </div>

      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="alerts.length"
        noun="alerts"
        @load-more="loadMore()"
      />
    </div>

    <ConfirmDialog
      v-model:open="resolveModalOpen"
      v-model:reason="resolutionNote"
      :submitting="resolving"
      :close-on-confirm="false"
      :title="`Resolve ${resolvingAlert?.id ?? ''}`"
      description="Only resolve once everyone involved is confirmed safe."
      confirm-label="Resolve"
      submitting-label="Resolving…"
      tone="neutral"
      :require-reason="true"
      reason-label="Resolution Note"
      reason-placeholder="Who you reached and what happened"
      @confirm="confirmResolution"
    />

    <SosLocationModal :incident="locationAlert" @close="locationAlert = null" />
  </div>
</template>
