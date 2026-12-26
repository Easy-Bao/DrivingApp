<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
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
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useUrlQuery,
} from '@/shared'
import { DocumentPreviewPane } from '@/features/documents'
import {
  formatCredits,
  TOP_UP_STATUS_LABELS,
  topUpStatusTone,
  usePendingTopUps,
  useTopUpHistory,
  useTopUpProof,
  type TopUpHistoryFilter,
  type TopUpRecord,
} from '@/features/credits'

function parseHistoryFilter(value: string): TopUpHistoryFilter {
  const normalized = value.trim().toLowerCase()
  if (normalized === 'approved' || normalized === 'rejected') return normalized
  return 'reviewed'
}

const searchQuery = useUrlQuery('q', '')
const statusFilter = useUrlQuery<TopUpHistoryFilter>('status', 'reviewed', parseHistoryFilter)

const { pendingTopUps } = usePendingTopUps()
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
} = useTopUpHistory({ search: searchQuery, status: statusFilter })
const proof = useTopUpProof()

const inspected = ref<TopUpRecord | null>(null)

const hasActiveFilters = computed(
  () => searchQuery.value.trim().length > 0 || statusFilter.value !== 'reviewed',
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(topUps, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})

const emptyTitle = computed(() => {
  if (searching.value || (loading.value && !loaded.value)) return 'Loading top-up history…'
  if (searchQuery.value.trim()) return 'No matching top-ups'
  if (statusFilter.value === 'approved') return 'No approved top-ups yet'
  if (statusFilter.value === 'rejected') return 'No rejected top-ups yet'
  return 'No top-up history yet'
})

const emptyDescription = computed(() => {
  if (searching.value || (loading.value && !loaded.value)) return ''
  if (searchQuery.value.trim()) return ''
  if (statusFilter.value === 'approved') return 'Approved driver top-ups appear here.'
  if (statusFilter.value === 'rejected') return 'Rejected top-up requests appear here.'
  return 'Reviewed driver top-ups appear here.'
})

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'reviewed'
}

function openDetails(topUp: TopUpRecord) {
  inspected.value = topUp
  void proof.open(topUp.id)
}

function openRow(event: Event, topUp: TopUpRecord) {
  if (isInteractiveTarget(event)) return
  openDetails(topUp)
}

function closeDetails() {
  inspected.value = null
  proof.release()
}

function filterByDriver(topUp: TopUpRecord) {
  searchQuery.value = topUp.driverPhone || topUp.driverName
  closeDetails()
}

function exportHistoryCsv() {
  exportToCsv(
    `easyride-top-up-history-${statusFilter.value}`,
    [
      'Top-up ID',
      'Driver',
      'Phone',
      'Paid PHP',
      'Commission PHP',
      'Credits Added',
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
      (topUp.priceCentavos / 100).toFixed(2),
      (topUp.commissionCentavos / 100).toFixed(2),
      topUp.status === 'approved' ? topUp.amount : 0,
      topUp.payerReference,
      TOP_UP_STATUS_LABELS[topUp.status],
      topUp.rejectionReason,
      topUp.reviewerName || 'An admin',
      topUp.createdAt,
      topUp.reviewedAt ?? '',
    ]),
  )
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Top-up History">
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/payments/top-ups"
            class="h-8 px-3 inline-flex items-center border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium rounded-lg press"
          >
            Pending queue{{ pendingTopUps.length > 0 ? ` (${pendingTopUps.length})` : '' }}
          </RouterLink>
          <RouterLink
            to="/config/top-up-payment"
            class="h-8 px-3 inline-flex items-center border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium rounded-lg press"
          >
            Payment QR settings
          </RouterLink>
        </div>
      </template>
    </PageHeader>

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <SearchField
          v-model="searchQuery"
          placeholder="Search top-up ID, driver, phone, bank reference..."
          aria-label="Search top-up history"
          class="lg:w-80"
        />
        <div class="flex flex-wrap items-center gap-2">
          <SegmentedToggle
            v-model="statusFilter"
            aria-label="Filter top-up history by decision"
            :options="[
              { label: 'All Decisions', value: 'reviewed' },
              { label: 'Approved', value: 'approved' },
              { label: 'Rejected', value: 'rejected' },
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
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportHistoryCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <DataTable :aria-busy="searching || (loading && !loaded)">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Top-up ID</th>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4 text-end">Amount</th>
            <th class="py-2.5 px-4">Bank Reference</th>
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4">Decision &amp; Reviewer</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="topUp in paginatedItems"
            :key="topUp.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openRow($event, topUp)"
          >
            <td class="py-3 px-4">
              <BookingIdCell :booking-id="topUp.reference" label="Top-up ID" />
              <div class="text-[11px] text-neutral-500">
                {{ formatTimestamp(topUp.createdAt) }}
              </div>
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <button
                type="button"
                class="inline-flex min-h-6 items-center font-semibold text-neutral-900 hover:underline text-start cursor-pointer"
                :title="`Filter history for ${topUp.driverName}`"
                @click="filterByDriver(topUp)"
              >
                {{ topUp.driverName }}
              </button>
              <div
                class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500 tabular-nums"
              >
                <span v-if="topUp.driverPhone">{{ topUp.driverPhone }}</span>
                <span :class="topUp.driverBalance < 0 ? 'text-rose-700 font-medium' : ''">
                  {{ formatCredits(topUp.driverBalance) }}
                </span>
              </div>
            </td>
            <td data-label="Amount" class="py-3 px-4 text-end tabular-nums">
              <div class="font-semibold text-neutral-900">
                {{ formatCentavos(topUp.priceCentavos) }}
              </div>
              <div
                class="text-[11px]"
                :class="topUp.status === 'approved' ? 'text-emerald-700' : 'text-neutral-500'"
              >
                {{
                  topUp.status === 'approved' ? `+${formatCredits(topUp.amount)}` : 'Not credited'
                }}
              </div>
            </td>
            <td
              data-label="Bank Reference"
              class="py-3 px-4 font-mono text-neutral-700 max-w-44 min-w-0 break-all"
            >
              {{ topUp.payerReference || '—' }}
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="topUp.status === 'rejected'"
                :label="TOP_UP_STATUS_LABELS[topUp.status]"
                :tone="topUpStatusTone(topUp.status)"
              />
              <span v-else class="text-neutral-600">{{ TOP_UP_STATUS_LABELS[topUp.status] }}</span>
            </td>
            <td data-label="Decision &amp; Reviewer" class="py-3 px-4 max-w-xs">
              <div
                v-if="topUp.status === 'rejected'"
                class="text-rose-800 font-medium line-clamp-2"
                :title="topUp.rejectionReason || 'No reason recorded'"
              >
                {{ topUp.rejectionReason || 'No reason recorded' }}
              </div>
              <div v-else class="text-neutral-800">Credits added</div>
              <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500 mt-0.5">
                <span>{{ topUp.reviewerName || 'An admin' }}</span>
                <span v-if="topUp.reviewedAt">{{ formatTimestamp(topUp.reviewedAt) }}</span>
              </div>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button type="button" class="row-action press gap-1" @click="openDetails(topUp)">
                <span>View</span>
                <Icon
                  icon="lucide:chevron-right"
                  class="text-xs text-neutral-400"
                  aria-hidden="true"
                />
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="7"
            :loading="searching || (loading && !loaded)"
            :title="emptyTitle"
            :description="searching || (loading && !loaded) ? undefined : emptyDescription"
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
      :open="Boolean(inspected)"
      :title="inspected ? `Top-up ${inspected.reference}` : ''"
      size="2xl"
      close-label="Close"
      @update:open="!$event && closeDetails()"
    >
      <template v-if="inspected" #subtitle>
        <div
          class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500 tabular-nums"
        >
          <span class="font-medium text-neutral-800">{{ inspected.driverName }}</span>
          <span v-if="inspected.driverPhone">{{ inspected.driverPhone }}</span>
          <span class="font-semibold text-neutral-900">{{
            formatCentavos(inspected.priceCentavos)
          }}</span>
        </div>
      </template>

      <div v-if="inspected" class="grid items-start gap-4 sm:grid-cols-2 text-xs">
        <DocumentPreviewPane
          :url="proof.url.value"
          :loading="proof.loading.value"
          :error="proof.error.value"
          :alt="`Payment screenshot for ${inspected.reference}`"
          loading-text="Opening screenshot…"
          @retry="proof.open(inspected.id)"
        />

        <div class="min-w-0 space-y-4">
          <div
            class="p-3 rounded-lg space-y-1.5"
            :class="inspected.status === 'approved' ? 'bg-emerald-50/70' : 'bg-rose-50/80'"
          >
            <div class="flex flex-wrap items-center justify-between gap-2">
              <StatusBadge
                v-if="inspected.status === 'rejected'"
                :label="TOP_UP_STATUS_LABELS[inspected.status]"
                :tone="topUpStatusTone(inspected.status)"
              />
              <span v-else class="font-semibold text-emerald-900">Approved</span>
              <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-600">
                <span>{{ inspected.reviewerName || 'An admin' }}</span>
                <span v-if="inspected.reviewedAt">{{ formatTimestamp(inspected.reviewedAt) }}</span>
              </div>
            </div>
            <p v-if="inspected.status === 'approved'" class="text-emerald-900 font-medium">
              Added {{ formatCredits(inspected.amount) }} to {{ inspected.driverName }}.
            </p>
            <p v-else class="text-rose-900 font-medium">
              {{ inspected.rejectionReason || 'No rejection reason recorded.' }}
            </p>
          </div>

          <dl class="grid grid-cols-2 gap-x-4 gap-y-3">
            <div>
              <dt class="text-[11px] text-neutral-500">Credits</dt>
              <dd class="font-semibold tabular-nums text-neutral-900">
                {{ formatCredits(inspected.amount) }}
              </dd>
            </div>
            <div>
              <dt class="text-[11px] text-neutral-500">Paid</dt>
              <dd class="font-semibold tabular-nums text-neutral-900">
                {{ formatCentavos(inspected.priceCentavos) }}
              </dd>
              <dd class="text-[11px] tabular-nums text-neutral-500">
                Commission {{ formatCentavos(inspected.commissionCentavos) }}
              </dd>
            </div>
            <div class="min-w-0">
              <dt class="text-[11px] text-neutral-500">Bank reference</dt>
              <dd class="font-mono text-neutral-900 break-all">
                {{ inspected.payerReference || '—' }}
              </dd>
            </div>
            <div>
              <dt class="text-[11px] text-neutral-500">Current driver balance</dt>
              <dd
                class="tabular-nums"
                :class="
                  inspected.driverBalance < 0 ? 'text-rose-700 font-semibold' : 'text-neutral-900'
                "
              >
                {{ formatCredits(inspected.driverBalance) }}
              </dd>
            </div>
            <div>
              <dt class="text-[11px] text-neutral-500">Submitted</dt>
              <dd class="text-neutral-900">{{ formatTimestamp(inspected.createdAt) }}</dd>
            </div>
          </dl>
        </div>
      </div>

      <template #footer>
        <div v-if="inspected" class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            type="button"
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium cursor-pointer press"
            @click="filterByDriver(inspected)"
          >
            Filter driver history
          </button>
          <button
            type="button"
            class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
            @click="closeDetails"
          >
            Close
          </button>
        </div>
      </template>
    </ModalDialog>
  </div>
</template>
