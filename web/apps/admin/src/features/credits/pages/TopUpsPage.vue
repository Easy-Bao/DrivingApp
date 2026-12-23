<script setup lang="ts">
import { computed, inject, reactive, ref, watch } from 'vue'
import { routeLocationKey } from 'vue-router'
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
  SegmentedToggle,
  StatusBadge,
  TablePagination,
  ToastBanner,
  exportToCsv,
  formatPhp,
  formatTimestamp,
  useDataTable,
  useToast,
} from '@/shared'
import { DocumentPreviewPane } from '@/features/documents'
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

const route = inject(routeLocationKey, null)

function readQueryValue(value: unknown): string {
  if (Array.isArray(value)) return typeof value[0] === 'string' ? value[0] : ''
  return typeof value === 'string' ? value : ''
}

function parseStatusFilter(value: unknown): TopUpStatusFilter {
  const normalized = readQueryValue(value).trim().toLowerCase()
  if (
    normalized === 'pending' ||
    normalized === 'approved' ||
    normalized === 'rejected' ||
    normalized === 'all'
  ) {
    return normalized
  }
  return 'pending'
}

const searchQuery = ref(readQueryValue(route?.query.q))
const statusFilter = ref<TopUpStatusFilter>(parseStatusFilter(route?.query.status))

if (route) {
  watch(
    () => [route.query.q, route.query.status] as const,
    ([nextQuery, nextStatus]) => {
      const parsedQuery = readQueryValue(nextQuery)
      if (parsedQuery !== searchQuery.value) searchQuery.value = parsedQuery
      if (nextStatus !== undefined) statusFilter.value = parseStatusFilter(nextStatus)
    },
  )
}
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
const showDecisionColumn = computed(() => statusFilter.value !== 'pending')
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
const balanceAfterApproval = computed(() =>
  reviewed.value ? reviewed.value.driverBalance + reviewed.value.amount : 0,
)

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'pending'
}

function exportTopUpsCsv() {
  if (topUps.value.length === 0) return
  exportToCsv(
    `easyride-top-ups-${statusFilter.value}`,
    [
      'Top-up ID',
      'Driver',
      'Phone',
      'Amount PHP',
      'Bank Reference',
      'Status',
      'Rejection Reason',
      'Reviewed By',
      'Submitted',
      'Reviewed',
    ],
    topUps.value.map((topUp) => [
      topUp.reference,
      topUp.driverName,
      topUp.driverPhone,
      topUp.amount.toFixed(2),
      topUp.payerReference,
      TOP_UP_STATUS_LABELS[topUp.status],
      topUp.rejectionReason,
      topUp.reviewerName || '',
      topUp.createdAt,
      topUp.reviewedAt ?? '',
    ]),
  )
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

function forceCloseReview() {
  reviewed.value = null
  rejectingMode.value = false
  proof.release()
}

function closeReview() {
  if (submitting.value) return
  forceCloseReview()
}

async function approveReviewed() {
  if (!reviewed.value || !canApprove.value) return
  submitting.value = true
  try {
    const result = await approve(reviewed.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      if ('conflict' in result && result.conflict) forceCloseReview()
      return
    }
    showToast(result.message, 'success')
    forceCloseReview()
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
      if ('conflict' in result && result.conflict) forceCloseReview()
      return
    }
    showToast(result.message, 'warning')
    forceCloseReview()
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
    >
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/payments/top-up-history"
            class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
          >
            Top-up history
          </RouterLink>
          <RouterLink
            to="/config/top-up-payment"
            class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
          >
            Payment QR settings
          </RouterLink>
        </div>
      </template>
    </PageHeader>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="table-toolbar">
        <SearchField
          v-model="searchQuery"
          placeholder="Search top-up ID, driver, phone, bank reference..."
          aria-label="Search credit top-ups"
          class="md:w-96"
        />
        <div class="flex flex-wrap items-center gap-2">
          <SegmentedToggle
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
            class="h-8 px-2.5 rounded-lg text-xs font-medium text-neutral-600 hover:text-neutral-900 hover:bg-neutral-100 cursor-pointer transition-colors"
            @click="resetFilters"
          >
            Reset
          </button>
          <button
            type="button"
            :disabled="topUps.length === 0"
            class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportTopUpsCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <DataTable :aria-busy="searching || (loading && !loaded)">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Top-up ID</th>
            <th class="py-3 px-4">Driver</th>
            <th class="py-3 px-4">Amount</th>
            <th class="py-3 px-4">Bank Reference</th>
            <th class="py-3 px-4">Status</th>
            <th v-if="showDecisionColumn" class="py-3 px-4">Decision</th>
            <th class="py-3 px-4 text-end">Action</th>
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
            <td data-label="Driver" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ topUp.driverName }}</div>
              <div class="text-[11px] font-mono text-neutral-500">
                {{ topUp.driverPhone || '—' }} ·
                <span :class="topUp.driverBalance < 0 ? 'text-rose-700 font-semibold' : ''">
                  {{ formatCredits(topUp.driverBalance) }}
                </span>
              </div>
            </td>
            <td
              data-label="Amount"
              class="py-3 px-4 font-mono font-bold tabular-nums text-neutral-900"
            >
              {{ formatPhp(topUp.amount) }}
            </td>
            <td
              data-label="Bank Reference"
              class="py-3 px-4 font-mono text-neutral-700 max-w-52 min-w-0 break-all"
            >
              {{ topUp.payerReference || '—' }}
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                :label="TOP_UP_STATUS_LABELS[topUp.status]"
                :tone="topUpStatusTone(topUp.status)"
              />
            </td>
            <td
              data-wide
              data-label="Decision"
              v-if="showDecisionColumn"
              class="py-3 px-4 max-w-xs"
            >
              <template v-if="topUp.status === 'pending'">
                <span class="text-neutral-500">Awaiting review</span>
              </template>
              <template v-else>
                <div
                  v-if="topUp.status === 'rejected'"
                  class="text-rose-800 font-medium line-clamp-2"
                  :title="topUp.rejectionReason || 'No reason recorded'"
                >
                  {{ topUp.rejectionReason || 'No reason recorded' }}
                </div>
                <div v-else class="text-emerald-800 font-medium">Credits added</div>
                <div class="text-[11px] text-neutral-500 mt-0.5">
                  {{ topUp.reviewerName || 'An admin'
                  }}{{ topUp.reviewedAt ? ` · ${formatTimestamp(topUp.reviewedAt)}` : '' }}
                </div>
              </template>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button
                type="button"
                class="px-3 py-1.5 rounded-lg font-semibold text-xs cursor-pointer press"
                :class="
                  topUp.status === 'pending'
                    ? 'bg-neutral-900 hover:bg-neutral-800 text-white'
                    : 'border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800'
                "
                @click="openReview(topUp)"
              >
                {{ topUp.status === 'pending' ? 'Review' : 'View' }}
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="showDecisionColumn ? 7 : 6"
            :loading="searching || (loading && !loaded)"
            :illustration="
              statusFilter === 'pending' && !searchQuery.trim() ? 'caughtUp' : 'search'
            "
            :title="
              searching || (loading && !loaded)
                ? 'Loading top-ups…'
                : statusFilter === 'pending' && !searchQuery.trim()
                  ? 'No top-ups waiting for review'
                  : 'No matching top-ups'
            "
            :description="
              searching || (loading && !loaded)
                ? undefined
                : statusFilter === 'pending' && !searchQuery.trim()
                  ? 'New driver bank transfers will appear here for confirmation. Check Top-up History for approved and rejected requests.'
                  : 'Try clearing the search or switching the status filter.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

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
      :dismissible="!submitting"
      :title="reviewed ? `Top-up ${reviewed.reference}` : ''"
      :subtitle="
        reviewed
          ? `${reviewed.driverName}${reviewed.driverPhone ? ` (${reviewed.driverPhone})` : ''} · ${formatPhp(reviewed.amount)}`
          : undefined
      "
      size="2xl"
      close-label="Close"
      @update:open="!$event && closeReview()"
    >
      <template v-if="reviewed" #header-meta>
        <StatusBadge
          :label="TOP_UP_STATUS_LABELS[reviewed.status]"
          :tone="topUpStatusTone(reviewed.status)"
        />
      </template>

      <div v-if="reviewed" class="grid items-start gap-4 sm:grid-cols-2 text-xs">
        <DocumentPreviewPane
          :url="proof.url.value"
          :loading="proof.loading.value"
          :error="proof.error.value"
          :alt="`Payment screenshot for ${reviewed.reference}`"
          loading-text="Opening screenshot…"
          @retry="proof.open(reviewed.id)"
        />

        <div class="min-w-0 space-y-4">
          <dl class="grid grid-cols-2 gap-x-4 gap-y-3">
            <div>
              <dt class="text-[11px] text-neutral-500">Credits</dt>
              <dd class="font-mono font-bold text-neutral-900">
                {{ formatCredits(reviewed.amount) }}
              </dd>
            </div>
            <div class="min-w-0">
              <dt class="text-[11px] text-neutral-500">Bank reference</dt>
              <dd class="font-mono text-neutral-900 break-all">
                {{ reviewed.payerReference || '—' }}
              </dd>
            </div>
            <div>
              <dt class="text-[11px] text-neutral-500">Driver balance</dt>
              <dd
                class="font-mono"
                :class="
                  reviewed.driverBalance < 0 ? 'text-rose-700 font-semibold' : 'text-neutral-900'
                "
              >
                {{ formatCredits(reviewed.driverBalance) }}
              </dd>
              <dd v-if="isPending" class="text-[11px] font-mono text-emerald-700">
                After approval: {{ formatCredits(balanceAfterApproval) }}
              </dd>
            </div>
            <div>
              <dt class="text-[11px] text-neutral-500">Sent</dt>
              <dd class="text-neutral-900">{{ formatTimestamp(reviewed.createdAt) }}</dd>
            </div>
          </dl>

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
              {{ reviewed.reviewerName || 'An admin'
              }}{{ reviewed.reviewedAt ? ` · ${formatTimestamp(reviewed.reviewedAt)}` : '' }}
            </p>
          </div>

          <template v-else>
            <div
              v-if="!rejectingMode"
              class="grid gap-2.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
            >
              <label class="flex items-center space-x-2 cursor-pointer">
                <input
                  v-model="checklist.received"
                  type="checkbox"
                  :disabled="submitting"
                  class="accent-neutral-900"
                />
                <span class="text-neutral-800">Payment is in the bank account</span>
              </label>
              <label class="flex items-center space-x-2 cursor-pointer">
                <input
                  v-model="checklist.amountMatches"
                  type="checkbox"
                  :disabled="submitting"
                  class="accent-neutral-900"
                />
                <span class="text-neutral-800">Amount is {{ formatPhp(reviewed.amount) }}</span>
              </label>
            </div>

            <div v-else class="p-3 bg-rose-50 border border-rose-200 space-y-2 rounded-lg">
              <div class="text-[11px] font-semibold uppercase text-rose-900">
                Reason for rejection
              </div>
              <BaseSelect
                v-model="rejectionGround"
                :disabled="submitting"
                aria-label="Reason for rejection"
                placeholder="Choose a reason..."
                :options="TOP_UP_REJECTION_GROUNDS"
              />
              <div class="flex items-center justify-between gap-2 pt-0.5">
                <label for="top-up-rejection-note" class="text-[11px] font-medium text-rose-900">
                  Additional details (optional)
                </label>
                <span class="text-[11px] font-mono tabular-nums text-rose-900/75">
                  {{ rejectionNote.length }}/300
                </span>
              </div>
              <textarea
                id="top-up-rejection-note"
                v-model="rejectionNote"
                :disabled="submitting"
                rows="2"
                maxlength="300"
                placeholder="Add details for the driver (optional)"
                class="w-full px-2.5 py-2 border border-rose-200 rounded-lg bg-white text-neutral-900 focus:outline-none focus:border-rose-700 focus:ring-1 focus:ring-rose-700 disabled:opacity-60 disabled:cursor-not-allowed"
              />
              <p class="text-[11px] text-rose-900/80">The driver sees this reason.</p>
            </div>
          </template>
        </div>
      </div>

      <template #footer>
        <div v-if="isPending" class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            v-if="!rejectingMode"
            type="button"
            :disabled="submitting"
            class="px-3 py-2 rounded-lg border border-rose-300 bg-white text-rose-700 hover:bg-rose-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
            @click="rejectingMode = true"
          >
            Reject Top-up
          </button>
          <button
            v-else
            type="button"
            :disabled="submitting"
            class="px-3 py-2 rounded-lg border border-neutral-300 bg-white text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
            @click="rejectingMode = false"
          >
            Back to Approval
          </button>
          <div class="flex items-center gap-2">
            <button
              type="button"
              :disabled="submitting"
              class="px-3 py-2 rounded-lg bg-white border border-neutral-300 hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
              @click="closeReview"
            >
              Cancel
            </button>
            <button
              v-if="rejectingMode"
              type="button"
              :disabled="!rejectionReason || submitting"
              class="px-4 py-2 rounded-lg bg-rose-600 hover:bg-rose-700 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
              @click="rejectReviewed"
            >
              {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
            </button>
            <button
              v-else
              type="button"
              :disabled="!canApprove"
              class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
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
