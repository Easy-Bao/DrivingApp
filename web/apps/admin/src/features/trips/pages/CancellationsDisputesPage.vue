<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  useCancellationDisputes,
  type CancellationCase,
  type ReviewableResponsibility,
  type TripRecord,
} from '@/features/trips'
import TripDetailsModal from '@/features/trips/components/TripDetailsModal.vue'
import {
  BaseSelect,
  BookingIdCell,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  ModalDialog,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  ToastBanner,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useToast,
  useUrlQuery,
} from '@/shared'

const searchQuery = useUrlQuery('q', '')
const statusFilter = useUrlQuery<'ALL' | 'NEEDS_REVIEW' | 'DECIDED'>(
  'status',
  'NEEDS_REVIEW',
  (raw) => (raw === 'ALL' || raw === 'NEEDS_REVIEW' || raw === 'DECIDED' ? raw : 'NEEDS_REVIEW'),
)

const {
  disputes,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
  responsibilityLabels,
  resolveDispute,
} = useCancellationDisputes({ search: searchQuery, status: statusFilter })

const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const reviewingCase = ref<CancellationCase | null>(null)
const inspectingTrip = ref<TripRecord | null>(null)
const decision = ref<ReviewableResponsibility>('no_fault')
const auditNote = ref('')
const noteTouched = ref(false)
const auditNoteInput = ref<HTMLTextAreaElement | null>(null)
const formError = ref('')
const saving = ref(false)

const noteError = computed(() =>
  noteTouched.value && !auditNote.value.trim() ? 'Enter a note explaining your decision.' : '',
)

const responsibilityOptions: { label: string; value: ReviewableResponsibility }[] = [
  { label: 'No Fault', value: 'no_fault' },
  { label: 'Driver Fault', value: 'driver_fault' },
  { label: 'Rider Fault', value: 'passenger_fault' },
  { label: 'System Fault', value: 'system_fault' },
  { label: 'Safety Related', value: 'safety_related' },
]

const creditOutcome = computed(() => {
  const target = reviewingCase.value
  if (!target) return ''

  const riderPauseNote =
    target.cancelledByRole === 'passenger'
      ? decision.value === 'passenger_fault'
        ? ' Counts toward the rider’s 24-hour booking pause.'
        : ' Clears this cancellation from the rider’s booking pause.'
      : ''

  if (!target.hasDriver) {
    return `No driver was assigned to this trip, so no driver credits are affected.${riderPauseNote}`
  }

  if (target.cancelledByRole !== 'driver') {
    if (decision.value === 'passenger_fault') {
      return `No 10-credit driver penalty applies. Refunds the 5-credit booking fee to the driver if not already refunded.${riderPauseNote}`
    }
    if (decision.value === 'driver_fault') {
      return `No 10-credit driver penalty applies to rider-cancelled trips. The 5-credit booking fee is not refunded, and this counts as a driver-fault cancellation.${riderPauseNote}`
    }
    return `No 10-credit driver penalty applies, and the 5-credit booking fee is not refunded.${riderPauseNote}`
  }

  if (decision.value === 'driver_fault') {
    if (!target.needsReview && target.responsibility !== 'driver_fault') {
      return 'Marks this trip as Driver Fault. Credit refunds already issued by a previous review are not reversed automatically.'
    }
    return 'The driver keeps the 10-credit cancellation penalty, and the 5-credit booking fee is not refunded.'
  }

  if (decision.value === 'passenger_fault') {
    return 'Refunds the 10-credit cancellation penalty (if charged) and the 5-credit booking fee to the driver.'
  }

  return 'Refunds the 10-credit cancellation penalty (if charged) to the driver. The 5-credit booking fee is not refunded.'
})

const outcomeToneClass = computed(() => {
  if (decision.value === 'driver_fault') {
    return 'bg-amber-50 text-amber-950'
  }
  if (decision.value === 'passenger_fault') {
    return 'bg-sky-50 text-sky-950'
  }
  return 'bg-emerald-50 text-emerald-950'
})

const filteredCases = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return disputes.value.filter((item) => {
    if (statusFilter.value === 'NEEDS_REVIEW' && !item.needsReview) return false
    if (statusFilter.value === 'DECIDED' && item.needsReview) return false
    if (!query) return true
    return (
      item.tripId.toLowerCase().includes(query) ||
      item.cancelledBy.toLowerCase().includes(query) ||
      item.riderName.toLowerCase().includes(query) ||
      (item.driverName ?? '').toLowerCase().includes(query) ||
      item.route.toLowerCase().includes(query) ||
      item.reason.toLowerCase().includes(query)
    )
  })
})

const hasActiveFilters = computed(
  () => searchQuery.value.trim() !== '' || statusFilter.value !== 'NEEDS_REVIEW',
)

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'NEEDS_REVIEW'
}

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedCases,
} = useDataTable(filteredCases, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})

function responsibilityTone(item: CancellationCase) {
  if (item.needsReview) return 'warning'
  if (item.responsibility === 'safety_related') return 'danger'
  return 'neutral'
}

function openResolutionModal(item: CancellationCase) {
  inspectingTrip.value = null
  reviewingCase.value = item
  decision.value = responsibilityOptions.some((option) => option.value === item.responsibility)
    ? (item.responsibility as ReviewableResponsibility)
    : 'no_fault'
  auditNote.value = ''
  noteTouched.value = false
  formError.value = ''
}

function openCaseRow(event: Event, item: CancellationCase) {
  if (isInteractiveTarget(event)) return
  openResolutionModal(item)
}

function closeResolutionModal() {
  if (saving.value) return
  reviewingCase.value = null
}

function openTripDetails(trip: TripRecord) {
  reviewingCase.value = null
  inspectingTrip.value = trip
}

async function applyResolution() {
  const target = reviewingCase.value
  if (!target || saving.value) return
  noteTouched.value = true
  if (!auditNote.value.trim()) {
    auditNoteInput.value?.focus()
    return
  }
  saving.value = true
  formError.value = ''
  try {
    const result = await resolveDispute(target, {
      responsibility: decision.value,
      auditNote: auditNote.value,
    })
    if (!result.ok) {
      formError.value = result.error
      return
    }
    showToast(`${target.tripId} marked ${responsibilityLabels[decision.value]}.`, 'success')
    reviewingCase.value = null
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Disputes" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
          <div class="w-full sm:w-64">
            <SearchField
              v-model="searchQuery"
              placeholder="Search trip, person, place, reason..."
              aria-label="Search cancelled trips"
            />
          </div>
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter cancelled trips"
            :options="[
              { label: 'Needs Review', value: 'NEEDS_REVIEW' },
              { label: 'Decided', value: 'DECIDED' },
              { label: 'All Cancelled Trips', value: 'ALL' },
            ]"
          />
          <button
            v-if="hasActiveFilters"
            type="button"
            class="h-8 px-2.5 rounded-lg text-xs font-medium text-neutral-600 hover:text-neutral-900 hover:bg-neutral-100 cursor-pointer transition-colors"
            @click="resetFilters"
          >
            Reset
          </button>
        </div>
      </div>

      <DataTable :aria-busy="searching || (loading && !loaded)">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Trip</th>
            <th class="py-2.5 px-4">Cancelled By</th>
            <th class="py-2.5 px-4">Reason &amp; Route</th>
            <th class="py-2.5 px-4">Responsibility</th>
            <th class="py-2.5 px-4">Decision</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="dispute in paginatedCases"
            :key="dispute.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openCaseRow($event, dispute)"
          >
            <td class="py-3 px-4">
              <BookingIdCell :booking-id="dispute.tripId" label="Booking ID" />
              <div class="text-[11px] text-neutral-500">
                {{ formatTimestamp(dispute.requestedAt) }}
              </div>
            </td>
            <td data-label="Cancelled By" class="py-3 px-4 font-medium text-neutral-900">
              {{ dispute.cancelledBy }}
            </td>
            <td data-label="Reason &amp; Route" class="py-3 px-4 text-neutral-600 max-w-xs">
              <div>{{ dispute.reason }}</div>
              <div
                v-if="dispute.details"
                class="text-neutral-700 mt-0.5 line-clamp-2"
                :title="dispute.details"
              >
                “{{ dispute.details }}”
              </div>
              <div class="text-[11px] text-neutral-500 mt-0.5 truncate" :title="dispute.route">
                {{ dispute.route }}
              </div>
            </td>
            <td data-label="Responsibility" class="py-3 px-4">
              <StatusBadge
                v-if="dispute.needsReview || dispute.responsibility === 'safety_related'"
                :label="responsibilityLabels[dispute.responsibility]"
                :tone="responsibilityTone(dispute)"
              />
              <span v-else class="text-neutral-700">
                {{ responsibilityLabels[dispute.responsibility] }}
              </span>
            </td>
            <td data-wide data-label="Decision" class="py-3 px-4 max-w-xs">
              <template v-if="dispute.reviewNote">
                <div class="text-neutral-800 line-clamp-2" :title="dispute.reviewNote">
                  {{ dispute.reviewNote }}
                </div>
                <div
                  class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500 mt-0.5"
                >
                  <span>{{ dispute.reviewedBy || 'Admin' }}</span>
                  <span v-if="dispute.reviewedAt">{{ formatTimestamp(dispute.reviewedAt) }}</span>
                </div>
              </template>
              <span v-else class="text-neutral-400">—</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <div class="inline-flex items-center gap-1.5">
                <button
                  type="button"
                  class="row-action press"
                  @click="openTripDetails(dispute.trip)"
                >
                  View Trip
                </button>
                <button
                  type="button"
                  class="row-action press gap-1"
                  @click="openResolutionModal(dispute)"
                >
                  <span>{{ dispute.needsReview ? 'Review' : 'Change' }}</span>
                  <Icon
                    icon="lucide:chevron-right"
                    class="text-xs text-neutral-400"
                    aria-hidden="true"
                  />
                </button>
              </div>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedCases.length === 0"
            :colspan="6"
            :loading="searching || (loading && !loaded)"
            :title="
              searching || (loading && !loaded)
                ? 'Loading cancelled trips…'
                : statusFilter === 'NEEDS_REVIEW' && !searchQuery.trim()
                  ? 'No cancelled trip needs a review.'
                  : 'No cancelled trips match these filters'
            "
            :description="
              searching || (loading && !loaded)
                ? undefined
                : statusFilter === 'NEEDS_REVIEW' && !searchQuery.trim()
                  ? 'Disputed cancellations waiting for a fault decision appear here.'
                  : undefined
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredCases.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="disputes.length"
        noun="cancelled trips"
        @load-more="loadMore()"
      />
    </div>

    <ModalDialog
      :open="Boolean(reviewingCase)"
      :dismissible="!saving"
      :title="reviewingCase ? `Who Is Responsible (${reviewingCase.tripId})` : ''"
      size="md"
      close-label="Close"
      @update:open="(open) => !open && closeResolutionModal()"
    >
      <template v-if="reviewingCase" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-medium text-neutral-800">{{ reviewingCase.cancelledBy }}</span>
          <span>{{ reviewingCase.reason }}</span>
        </div>
      </template>

      <form
        v-if="reviewingCase"
        id="dispute-resolution-form"
        novalidate
        class="space-y-3.5 text-xs"
        @submit.prevent="applyResolution"
      >
        <div class="p-3 bg-neutral-50 rounded-lg space-y-1.5">
          <div class="flex flex-wrap items-center justify-between gap-2">
            <span class="font-semibold text-neutral-800">{{ reviewingCase.route }}</span>
            <button
              type="button"
              class="text-[11px] font-medium text-neutral-700 hover:text-neutral-950 underline cursor-pointer"
              @click="openTripDetails(reviewingCase.trip)"
            >
              Inspect full trip timeline
            </button>
          </div>
          <div class="flex flex-wrap items-center gap-x-3 text-[11px] text-neutral-600">
            <span>
              Rider: <span class="font-medium text-neutral-900">{{ reviewingCase.riderName }}</span>
            </span>
            <span>
              Driver:
              <span class="font-medium text-neutral-900">
                {{ reviewingCase.driverName || 'Unassigned' }}
              </span>
            </span>
          </div>
          <p v-if="reviewingCase.details" class="text-neutral-800">“{{ reviewingCase.details }}”</p>
          <p v-if="reviewingCase.reviewNote" class="text-[11px] text-neutral-600">
            Previous review ({{ responsibilityLabels[reviewingCase.responsibility] }}):
            {{ reviewingCase.reviewNote }}
          </p>
        </div>

        <div>
          <div class="font-medium text-neutral-700 mb-1">Responsibility</div>
          <BaseSelect
            v-model="decision"
            :disabled="saving"
            aria-label="Select who is responsible"
            :full-width="true"
            :options="responsibilityOptions"
          />
          <p
            id="dispute-credit-outcome"
            aria-live="polite"
            class="mt-2 p-2.5 rounded-lg text-[11px] leading-relaxed"
            :class="outcomeToneClass"
          >
            {{ creditOutcome }}
          </p>
        </div>
        <div>
          <div class="flex items-center justify-between gap-2 mb-1">
            <label for="dispute-audit-note" class="block font-medium text-neutral-700">
              Note <span class="font-normal text-neutral-500">(required)</span>
            </label>
            <span class="text-[11px] tabular-nums text-neutral-500">
              {{ auditNote.length }}/500
            </span>
          </div>
          <textarea
            id="dispute-audit-note"
            ref="auditNoteInput"
            v-model="auditNote"
            :disabled="saving"
            :aria-invalid="Boolean(noteError || formError) || undefined"
            :aria-describedby="
              noteError ? 'dispute-audit-note-error' : formError ? 'dispute-form-error' : undefined
            "
            rows="3"
            required
            maxlength="500"
            placeholder="What you checked and why you decided this"
            class="w-full px-3 py-2 border rounded-lg focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:opacity-60 disabled:cursor-not-allowed"
            :class="
              noteError || formError
                ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @input="formError = ''"
            @blur="noteTouched = true"
          />
          <p
            v-if="noteError"
            id="dispute-audit-note-error"
            role="alert"
            class="mt-1 text-[11px] text-rose-700"
          >
            {{ noteError }}
          </p>
        </div>
        <p v-if="formError" id="dispute-form-error" role="alert" class="text-rose-700">
          {{ formError }}
        </p>
      </form>

      <template #footer>
        <button
          type="button"
          :disabled="saving"
          class="h-8 px-3 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-xs font-medium text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          @click="closeResolutionModal"
        >
          Cancel
        </button>
        <button
          type="submit"
          form="dispute-resolution-form"
          :disabled="!auditNote.trim() || saving"
          class="h-8 px-4 rounded-lg bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
        >
          {{ saving ? 'Saving…' : 'Save Decision' }}
        </button>
      </template>
    </ModalDialog>

    <TripDetailsModal :trip="inspectingTrip" @close="inspectingTrip = null" />
  </div>
</template>
