<script setup lang="ts">
import { computed, ref } from 'vue'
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
  useDataTable,
  useToast,
} from '@/shared'

const searchQuery = ref('')
const statusFilter = ref<'ALL' | 'NEEDS_REVIEW' | 'DECIDED'>('NEEDS_REVIEW')
const {
  disputes,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  hasMore,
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
const formError = ref('')
const saving = ref(false)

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
    return 'bg-amber-50 border-amber-200 text-amber-950'
  }
  if (decision.value === 'passenger_fault') {
    return 'bg-sky-50 border-sky-200 text-sky-950'
  }
  return 'bg-emerald-50 border-emerald-200 text-emerald-950'
})

const openReviewCount = computed(() => disputes.value.filter((item) => item.needsReview).length)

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
  reviewingCase.value = item
  decision.value = responsibilityOptions.some((option) => option.value === item.responsibility)
    ? (item.responsibility as ReviewableResponsibility)
    : 'no_fault'
  auditNote.value = ''
  formError.value = ''
}

function closeResolutionModal() {
  if (saving.value) return
  reviewingCase.value = null
}

function openTripDetails(trip: TripRecord) {
  inspectingTrip.value = trip
}

async function applyResolution() {
  const target = reviewingCase.value
  if (!target || saving.value) return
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
  <div class="space-y-6">
    <PageHeader
      title="Disputes"
      description="Decide who is responsible for cancelled trips that need a review."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
      >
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
        <span
          class="px-2.5 py-1 bg-neutral-50 border border-neutral-300 text-[11px] font-semibold text-neutral-800 tabular-nums self-start sm:self-auto rounded-lg"
        >
          <template v-if="statusFilter === 'NEEDS_REVIEW'">
            Needs review: {{ openReviewCount }}{{ hasMore ? '+' : '' }}
          </template>
          <template v-else>
            Needs review: {{ openReviewCount }} · Total: {{ disputes.length
            }}{{ hasMore ? '+' : '' }}
          </template>
        </span>
      </div>

      <div class="overflow-x-auto">
        <table
          class="w-full min-w-[880px] text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Trip</th>
              <th class="py-3 px-4">Cancelled By</th>
              <th class="py-3 px-4">Reason &amp; Route</th>
              <th class="py-3 px-4">Responsibility</th>
              <th class="py-3 px-4">Decision</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="dispute in paginatedCases"
              :key="dispute.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4">
                <BookingIdCell :booking-id="dispute.tripId" label="Booking ID" />
                <div class="text-[11px] text-neutral-500">
                  {{ formatTimestamp(dispute.requestedAt) }}
                </div>
              </td>
              <td class="py-3 px-4 font-medium text-neutral-900">{{ dispute.cancelledBy }}</td>
              <td class="py-3 px-4 text-neutral-600 max-w-xs">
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
              <td class="py-3 px-4">
                <StatusBadge
                  :label="responsibilityLabels[dispute.responsibility]"
                  :tone="responsibilityTone(dispute)"
                />
              </td>
              <td class="py-3 px-4 max-w-xs">
                <template v-if="dispute.reviewNote">
                  <div class="text-neutral-800 line-clamp-2" :title="dispute.reviewNote">
                    {{ dispute.reviewNote }}
                  </div>
                  <div class="text-[11px] text-neutral-500 mt-0.5">
                    {{ dispute.reviewedBy || 'Admin'
                    }}{{ dispute.reviewedAt ? ` · ${formatTimestamp(dispute.reviewedAt)}` : '' }}
                  </div>
                </template>
                <span v-else class="text-neutral-500">—</span>
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <div class="inline-flex items-center gap-1.5">
                  <button
                    type="button"
                    class="px-2.5 py-1 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold cursor-pointer press"
                    @click="openTripDetails(dispute.trip)"
                  >
                    View Trip
                  </button>
                  <button
                    type="button"
                    class="px-2.5 py-1 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
                    @click="openResolutionModal(dispute)"
                  >
                    {{ dispute.needsReview ? 'Review' : 'Change' }}
                  </button>
                </div>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedCases.length === 0"
              :colspan="6"
              :loading="searching || (loading && !loaded)"
              :icon="
                statusFilter === 'NEEDS_REVIEW' && !searchQuery.trim()
                  ? 'lucide:check-circle-2'
                  : 'lucide:search-x'
              "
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
                    ? 'Disputed cancellations waiting for a fault decision will appear here.'
                    : 'Try clearing the search or switching the status filter.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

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
      :title="reviewingCase ? `Who Is Responsible · ${reviewingCase.tripId}` : ''"
      :subtitle="reviewingCase ? `${reviewingCase.cancelledBy} · ${reviewingCase.reason}` : ''"
      size="md"
      close-label="Close"
      @update:open="(open) => !open && closeResolutionModal()"
    >
      <form
        v-if="reviewingCase"
        id="dispute-resolution-form"
        class="space-y-3.5 text-xs"
        @submit.prevent="applyResolution"
      >
        <div class="p-3 bg-neutral-50 border border-neutral-200 rounded-lg space-y-1.5">
          <div class="flex flex-wrap items-center justify-between gap-2">
            <span class="font-semibold text-neutral-800">{{ reviewingCase.route }}</span>
            <button
              type="button"
              class="text-[11px] font-semibold text-neutral-700 hover:text-neutral-950 underline cursor-pointer"
              @click="openTripDetails(reviewingCase.trip)"
            >
              Inspect full trip timeline
            </button>
          </div>
          <div class="text-[11px] text-neutral-600">
            Rider: <span class="font-medium text-neutral-900">{{ reviewingCase.riderName }}</span> ·
            Driver:
            <span class="font-medium text-neutral-900">
              {{ reviewingCase.driverName || 'Unassigned' }}
            </span>
          </div>
          <p v-if="reviewingCase.details" class="text-neutral-800">“{{ reviewingCase.details }}”</p>
          <p v-if="reviewingCase.reviewNote" class="text-[11px] text-neutral-600">
            Previous review ({{ responsibilityLabels[reviewingCase.responsibility] }}):
            {{ reviewingCase.reviewNote }}
          </p>
        </div>

        <div>
          <div class="font-semibold text-neutral-700 mb-1">Responsibility</div>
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
            class="mt-2 p-2.5 border rounded-lg text-[11px] leading-relaxed"
            :class="outcomeToneClass"
          >
            {{ creditOutcome }}
          </p>
        </div>
        <div>
          <div class="flex items-center justify-between gap-2 mb-1">
            <label for="dispute-audit-note" class="block font-semibold text-neutral-700">
              Note <span class="font-normal text-neutral-500">(required)</span>
            </label>
            <span class="text-[11px] font-mono tabular-nums text-neutral-500">
              {{ auditNote.length }}/500
            </span>
          </div>
          <textarea
            id="dispute-audit-note"
            v-model="auditNote"
            :disabled="saving"
            :aria-invalid="Boolean(formError) || undefined"
            :aria-describedby="formError ? 'dispute-form-error' : undefined"
            rows="3"
            required
            maxlength="500"
            placeholder="What you checked and why you decided this"
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:opacity-60 disabled:cursor-not-allowed"
            @input="formError = ''"
          />
        </div>
        <p v-if="formError" id="dispute-form-error" role="alert" class="text-rose-700">
          {{ formError }}
        </p>
      </form>

      <template #footer>
        <button
          type="button"
          :disabled="saving"
          class="px-4 py-2 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-xs font-semibold text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          @click="closeResolutionModal"
        >
          Cancel
        </button>
        <button
          type="submit"
          form="dispute-resolution-form"
          :disabled="!auditNote.trim() || saving"
          class="px-4 py-2 rounded-lg bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
        >
          {{ saving ? 'Saving…' : 'Save Decision' }}
        </button>
      </template>
    </ModalDialog>

    <TripDetailsModal :trip="inspectingTrip" @close="inspectingTrip = null" />
  </div>
</template>
