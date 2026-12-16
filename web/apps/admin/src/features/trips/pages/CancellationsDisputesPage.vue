<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  useCancellationDisputes,
  type CancellationCase,
  type ReviewableResponsibility,
} from '@/features/trips'
import {
  BaseSelect,
  EmptyTableRow,
  LoadErrorBanner,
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

const { disputes, hasMore, loaded, loading, error, refresh, responsibilityLabels, resolveDispute } =
  useCancellationDisputes()

const searchQuery = ref('')
const statusFilter = ref<'ALL' | 'NEEDS_REVIEW' | 'DECIDED'>('NEEDS_REVIEW')
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const reviewingCase = ref<CancellationCase | null>(null)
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
  if (decision.value === 'driver_fault')
    return 'The driver keeps the 10 credit cancellation penalty.'
  if (decision.value === 'passenger_fault') {
    return 'Any cancellation penalty and the 5 credit booking fee go back to the driver.'
  }
  return 'Any cancellation penalty goes back to the driver.'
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
      item.route.toLowerCase().includes(query) ||
      item.reason.toLowerCase().includes(query)
    )
  })
})

const hasActiveFilters = computed(
  () => searchQuery.value !== '' || statusFilter.value !== 'NEEDS_REVIEW',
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

async function applyResolution() {
  const target = reviewingCase.value
  if (!target || saving.value) return
  saving.value = true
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
        </div>
        <span
          class="px-2.5 py-1 bg-neutral-50 border border-neutral-300 text-[11px] font-semibold text-neutral-800 tabular-nums self-start sm:self-auto rounded-lg"
        >
          Needs review: {{ openReviewCount }} · Total: {{ disputes.length }}{{ hasMore ? '+' : '' }}
        </span>
      </div>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[880px] text-left text-xs" :aria-busy="loading && !loaded">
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
              <td class="py-3 px-4 font-mono">
                <div class="font-bold text-neutral-900">{{ dispute.tripId }}</div>
                <div class="text-[11px] text-neutral-500 font-sans">
                  {{ formatTimestamp(dispute.requestedAt) }}
                </div>
              </td>
              <td class="py-3 px-4 font-medium text-neutral-900">{{ dispute.cancelledBy }}</td>
              <td class="py-3 px-4 text-neutral-600 max-w-xs">
                <div>{{ dispute.reason }}</div>
                <div v-if="dispute.details" class="text-neutral-700 mt-0.5">
                  “{{ dispute.details }}”
                </div>
                <div class="text-[11px] text-neutral-500 mt-0.5">{{ dispute.route }}</div>
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="responsibilityLabels[dispute.responsibility]"
                  :tone="responsibilityTone(dispute)"
                />
              </td>
              <td class="py-3 px-4 max-w-xs">
                <template v-if="dispute.reviewNote">
                  <div class="text-neutral-800">{{ dispute.reviewNote }}</div>
                  <div class="text-[11px] text-neutral-500 mt-0.5">
                    {{ dispute.reviewedBy || 'Admin' }} · {{ formatTimestamp(dispute.reviewedAt) }}
                  </div>
                </template>
                <span v-else class="text-neutral-500">—</span>
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  type="button"
                  class="px-2.5 py-1 bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
                  @click="openResolutionModal(dispute)"
                >
                  {{ dispute.needsReview ? 'Review' : 'Change' }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedCases.length === 0"
              :colspan="6"
              :title="
                loaded
                  ? statusFilter === 'NEEDS_REVIEW' && !searchQuery
                    ? 'No cancelled trip needs a review.'
                    : 'No cancelled trips match these filters'
                  : 'Loading cancelled trips…'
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
    </div>

    <ModalDialog
      :open="Boolean(reviewingCase)"
      :title="reviewingCase ? `Who Is Responsible · ${reviewingCase.tripId}` : ''"
      :subtitle="reviewingCase ? `${reviewingCase.cancelledBy} · ${reviewingCase.reason}` : ''"
      size="md"
      close-label="Close"
      @update:open="(open) => !open && (reviewingCase = null)"
    >
      <form
        v-if="reviewingCase"
        id="dispute-resolution-form"
        class="space-y-3 text-xs"
        @submit.prevent="applyResolution"
      >
        <div>
          <div class="font-semibold text-neutral-700 mb-1">Responsibility</div>
          <BaseSelect
            v-model="decision"
            aria-label="Select who is responsible"
            :full-width="true"
            :options="responsibilityOptions"
          />
          <p id="dispute-credit-outcome" class="mt-1 text-[11px] text-neutral-500">
            {{ creditOutcome }}
          </p>
        </div>
        <div>
          <label for="dispute-audit-note" class="block font-semibold text-neutral-700 mb-1">
            Note
          </label>
          <textarea
            id="dispute-audit-note"
            v-model="auditNote"
            rows="3"
            required
            maxlength="500"
            placeholder="What you checked and why you decided this"
            class="w-full px-3 py-2 border border-neutral-200 focus:outline-none focus:border-neutral-900"
          />
        </div>
        <p v-if="formError" role="alert" class="text-rose-700">{{ formError }}</p>
      </form>

      <template #footer>
        <button
          type="button"
          class="px-4 py-2 bg-white border border-neutral-200 text-xs font-semibold text-neutral-700 cursor-pointer press"
          @click="reviewingCase = null"
        >
          Cancel
        </button>
        <button
          type="submit"
          form="dispute-resolution-form"
          :disabled="!auditNote.trim() || saving"
          class="px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 disabled:opacity-40 cursor-pointer press"
        >
          {{ saving ? 'Saving…' : 'Save Decision' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
