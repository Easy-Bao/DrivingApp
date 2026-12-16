<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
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
  formatPhp,
  formatTimestamp,
  useDataTable,
  useToast,
} from '@/shared'
import {
  formatCredits,
  TOP_UP_REJECTION_GROUNDS,
  TOP_UP_STATUS_LABELS,
  topUpStatusTone,
  useTopUpProof,
  useTopUps,
  type TopUpRecord,
  type TopUpStatusFilter,
} from '@/features/credits'

const searchQuery = ref('')
const statusFilter = ref<TopUpStatusFilter>('pending')
const {
  topUps,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
  approve,
  reject,
} = useTopUps({ search: searchQuery, status: statusFilter })
const proof = useTopUpProof()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const reviewed = ref<TopUpRecord | null>(null)
const rejectingMode = ref(false)
const rejectionGround = ref('')
const rejectionNote = ref('')
const submitting = ref(false)
const checklist = reactive({ received: false, amountMatches: false })

const hasActiveFilters = computed(
  () => searchQuery.value.trim().length > 0 || statusFilter.value !== 'pending',
)
const { currentPage, itemsPerPage, paginatedItems } = useDataTable(topUps, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})
const isPending = computed(() => reviewed.value?.status === 'pending')
const canApprove = computed(
  () => checklist.received && checklist.amountMatches && !submitting.value,
)
const rejectionReason = computed(() =>
  [rejectionGround.value.trim(), rejectionNote.value.trim()].filter(Boolean).join('. '),
)

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'pending'
}

function openReview(topUp: TopUpRecord) {
  reviewed.value = topUp
  rejectingMode.value = false
  rejectionGround.value = ''
  rejectionNote.value = ''
  checklist.received = false
  checklist.amountMatches = false
  void proof.open(topUp.id)
}

function closeReview() {
  reviewed.value = null
  rejectingMode.value = false
  proof.release()
}

async function approveReviewed() {
  if (!reviewed.value || !canApprove.value) return
  submitting.value = true
  try {
    const result = await approve(reviewed.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'success')
    closeReview()
  } finally {
    submitting.value = false
  }
}

async function rejectReviewed() {
  if (!reviewed.value || !rejectionReason.value || submitting.value) return
  submitting.value = true
  try {
    const result = await reject(reviewed.value, rejectionReason.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'warning')
    closeReview()
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Credit Top-ups"
      description="Check each bank payment before adding credits. Drivers need credits to take bookings."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
        <SearchField
          v-model="searchQuery"
          placeholder="Search top-up ID, driver, phone, bank reference..."
          aria-label="Search credit top-ups"
          class="md:w-96"
        />
        <div class="flex flex-wrap items-center gap-2">
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter by top-up status"
            :options="[
              { label: 'Pending Review', value: 'pending' },
              { label: 'Approved', value: 'approved' },
              { label: 'Rejected', value: 'rejected' },
              { label: 'All Statuses', value: 'all' },
            ]"
          />
          <button
            v-if="hasActiveFilters"
            type="button"
            class="px-3 py-1.5 border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 cursor-pointer press"
            @click="resetFilters"
          >
            Reset
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="min-w-[880px] w-full text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Top-up ID</th>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Amount</th>
              <th class="py-3 px-4">Bank Reference</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="topUp in paginatedItems"
              :key="topUp.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4">
                <BookingIdCell :booking-id="topUp.reference" label="Top-up ID" />
                <div class="text-[11px] text-neutral-500">
                  {{ formatTimestamp(topUp.createdAt) }}
                </div>
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ topUp.driverName }}</div>
                <div class="text-[11px] font-mono text-neutral-500">
                  {{ topUp.driverPhone || '—' }} · {{ formatCredits(topUp.driverBalance) }}
                </div>
              </td>
              <td class="py-3 px-4 font-mono font-bold tabular-nums text-neutral-900">
                {{ formatPhp(topUp.amount) }}
              </td>
              <td class="py-3 px-4 font-mono text-neutral-700">
                {{ topUp.payerReference || '—' }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="TOP_UP_STATUS_LABELS[topUp.status]"
                  :tone="topUpStatusTone(topUp.status)"
                />
              </td>
              <td class="py-3 px-4 text-right">
                <button
                  type="button"
                  class="px-3 py-1.5 bg-neutral-900 hover:bg-neutral-800 text-white font-semibold text-xs cursor-pointer press"
                  @click="openReview(topUp)"
                >
                  {{ topUp.status === 'pending' ? 'Review' : 'View' }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="6"
              :title="
                searching || (loading && !loaded)
                  ? 'Loading top-ups...'
                  : statusFilter === 'pending' && !searchQuery
                    ? 'No top-ups waiting for review'
                    : 'No matching top-ups'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="topUps.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="topUps.length"
        noun="top-ups"
        @load-more="loadMore()"
      />
    </div>

    <ModalDialog
      :open="Boolean(reviewed)"
      :title="reviewed ? `Top-up ${reviewed.reference}` : ''"
      :subtitle="reviewed ? `${reviewed.driverName} · ${formatPhp(reviewed.amount)}` : undefined"
      size="lg"
      close-label="Close"
      @update:open="!$event && closeReview()"
    >
      <div v-if="reviewed" class="space-y-4 text-xs">
        <dl class="grid grid-cols-2 sm:grid-cols-4 gap-3">
          <div>
            <dt class="text-[11px] text-neutral-500">Credits</dt>
            <dd class="font-mono font-bold text-neutral-900">
              {{ formatCredits(reviewed.amount) }}
            </dd>
          </div>
          <div>
            <dt class="text-[11px] text-neutral-500">Bank reference</dt>
            <dd class="font-mono text-neutral-900">{{ reviewed.payerReference || '—' }}</dd>
          </div>
          <div>
            <dt class="text-[11px] text-neutral-500">Driver balance</dt>
            <dd class="font-mono text-neutral-900">{{ formatCredits(reviewed.driverBalance) }}</dd>
          </div>
          <div>
            <dt class="text-[11px] text-neutral-500">Sent</dt>
            <dd class="text-neutral-900">{{ formatTimestamp(reviewed.createdAt) }}</dd>
          </div>
        </dl>

        <div
          class="bg-neutral-100 border border-neutral-200 p-3 flex flex-col items-center justify-center gap-2 min-h-40 rounded-lg"
        >
          <span v-if="proof.loading.value" class="text-neutral-500">Opening screenshot…</span>
          <span v-else-if="proof.error.value" class="text-rose-700">{{ proof.error.value }}</span>
          <template v-else-if="proof.url.value">
            <img
              :src="proof.url.value"
              :alt="`Payment screenshot for ${reviewed.reference}`"
              class="max-h-96 object-contain border border-neutral-200 bg-white rounded-lg"
            />
            <a
              :href="proof.url.value"
              target="_blank"
              rel="noopener"
              class="text-[11px] font-semibold text-neutral-700 underline"
            >
              Open full size
            </a>
          </template>
        </div>

        <div
          v-if="!isPending"
          class="p-3 bg-neutral-50 border border-neutral-200 rounded-lg space-y-1"
        >
          <StatusBadge
            :label="TOP_UP_STATUS_LABELS[reviewed.status]"
            :tone="topUpStatusTone(reviewed.status)"
          />
          <p v-if="reviewed.rejectionReason" class="text-neutral-800">
            {{ reviewed.rejectionReason }}
          </p>
          <p class="text-[11px] text-neutral-500">
            {{ reviewed.reviewerName || 'An admin' }} ·
            {{ reviewed.reviewedAt ? formatTimestamp(reviewed.reviewedAt) : '' }}
          </p>
        </div>

        <template v-else>
          <div
            v-if="!rejectingMode"
            class="grid grid-cols-1 sm:grid-cols-2 gap-2.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
          >
            <label class="flex items-center space-x-2 cursor-pointer">
              <input v-model="checklist.received" type="checkbox" class="accent-neutral-900" />
              <span class="text-neutral-800">Payment is in the bank account</span>
            </label>
            <label class="flex items-center space-x-2 cursor-pointer">
              <input v-model="checklist.amountMatches" type="checkbox" class="accent-neutral-900" />
              <span class="text-neutral-800">Amount is {{ formatPhp(reviewed.amount) }}</span>
            </label>
          </div>

          <div v-else class="p-3 bg-rose-50 border border-rose-200 space-y-2 rounded-lg">
            <div class="text-[11px] font-semibold uppercase text-rose-900">
              Reason for rejection
            </div>
            <BaseSelect
              v-model="rejectionGround"
              aria-label="Reason for rejection"
              placeholder="Choose a reason..."
              :options="TOP_UP_REJECTION_GROUNDS"
            />
            <textarea
              id="top-up-rejection-note"
              v-model="rejectionNote"
              rows="2"
              maxlength="300"
              placeholder="Add details for the driver (optional)"
              class="w-full px-2 py-1.5 border border-rose-200 rounded-lg bg-white text-neutral-900"
            />
            <p class="text-[11px] text-rose-900/80">The driver sees this reason.</p>
          </div>
        </template>
      </div>

      <template #footer>
        <div v-if="isPending" class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            v-if="!rejectingMode"
            type="button"
            class="px-3 py-2 border border-rose-300 text-rose-700 hover:bg-rose-50 text-xs font-semibold cursor-pointer"
            @click="rejectingMode = true"
          >
            Reject Top-up
          </button>
          <button
            v-else
            type="button"
            class="px-3 py-2 border border-neutral-300 text-neutral-700 hover:bg-neutral-50 text-xs font-semibold cursor-pointer"
            @click="rejectingMode = false"
          >
            Back to Approval
          </button>
          <div class="flex items-center gap-2">
            <button
              type="button"
              class="px-3 py-2 bg-white border border-neutral-300 text-neutral-700 text-xs font-semibold cursor-pointer press"
              @click="closeReview"
            >
              Cancel
            </button>
            <button
              v-if="rejectingMode"
              type="button"
              :disabled="!rejectionReason || submitting"
              class="px-4 py-2 bg-rose-600 hover:bg-rose-700 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer"
              @click="rejectReviewed"
            >
              {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
            </button>
            <button
              v-else
              type="button"
              :disabled="!canApprove"
              class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
              @click="approveReviewed"
            >
              {{ submitting ? 'Approving…' : 'Approve and Add Credits' }}
            </button>
          </div>
        </div>
      </template>
    </ModalDialog>
  </div>
</template>
