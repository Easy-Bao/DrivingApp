<script setup lang="ts">
import { computed, inject, ref, watch } from 'vue'
import { routeLocationKey } from 'vue-router'
import {
  BookingIdCell,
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
  formatPhp,
  formatTimestamp,
  useDataTable,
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

const route = inject(routeLocationKey, null)

function readQueryValue(value: unknown): string {
  if (Array.isArray(value)) return typeof value[0] === 'string' ? value[0] : ''
  return typeof value === 'string' ? value : ''
}

function parseHistoryFilter(value: unknown): TopUpHistoryFilter {
  const normalized = readQueryValue(value).trim().toLowerCase()
  if (normalized === 'approved' || normalized === 'rejected') return normalized
  return 'reviewed'
}

const searchQuery = ref(readQueryValue(route?.query.q))
const statusFilter = ref<TopUpHistoryFilter>(parseHistoryFilter(route?.query.status))

if (route) {
  watch(
    () => [route.query.q, route.query.status] as const,
    ([nextQuery, nextStatus]) => {
      const parsedQuery = readQueryValue(nextQuery)
      if (parsedQuery !== searchQuery.value) searchQuery.value = parsedQuery
      if (nextStatus !== undefined) statusFilter.value = parseHistoryFilter(nextStatus)
    },
  )
}

const { pendingTopUps } = usePendingTopUps()
const {
  topUps,
  hasMore,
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

const approvedRecords = computed(() =>
  topUps.value.filter((record) => record.status === 'approved'),
)
const rejectedRecords = computed(() =>
  topUps.value.filter((record) => record.status === 'rejected'),
)
const approvedCredits = computed(() =>
  approvedRecords.value.reduce((sum, record) => sum + record.amount, 0),
)
const rejectedAmount = computed(() =>
  rejectedRecords.value.reduce((sum, record) => sum + record.amount, 0),
)
const uniqueDriversCount = computed(
  () => new Set(topUps.value.map((record) => record.driverId)).size,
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
  if (searchQuery.value.trim()) return 'Try clearing the search or switching the decision filter.'
  if (statusFilter.value === 'approved') {
    return 'Approved driver credit top-ups will appear here once confirmed.'
  }
  if (statusFilter.value === 'rejected') {
    return 'Rejected driver top-up requests and their reasons will appear here.'
  }
  return 'Approved and rejected driver top-ups will appear here once reviewed.'
})

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'reviewed'
}

function openDetails(topUp: TopUpRecord) {
  inspected.value = topUp
  void proof.open(topUp.id)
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
      'Amount PHP',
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
      topUp.amount.toFixed(2),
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
  <div class="space-y-6">
    <PageHeader
      title="Top-up History"
      description="Completed credit top-up decisions across drivers, including approved credits and rejected requests."
    >
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/payments/top-ups"
            class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
          >
            Pending queue{{ pendingTopUps.length > 0 ? ` (${pendingTopUps.length})` : '' }}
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

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-1 sm:grid-cols-3 gap-4" :aria-busy="loading && !loaded">
      <template v-if="statusFilter === 'reviewed'">
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Approved Top-ups</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? `${approvedRecords.length}${hasMore ? '+' : ''}` : '—' }}
          </div>
          <p v-if="loaded" class="text-[11px] font-mono text-emerald-700 mt-0.5 tabular-nums">
            +{{ formatCredits(approvedCredits) }}
          </p>
        </div>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Rejected Top-ups</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? `${rejectedRecords.length}${hasMore ? '+' : ''}` : '—' }}
          </div>
          <p
            v-if="loaded"
            class="text-[11px] font-mono mt-0.5 tabular-nums"
            :class="rejectedRecords.length > 0 ? 'text-rose-700' : 'text-neutral-500'"
          >
            {{ formatPhp(rejectedAmount) }} declined
          </p>
        </div>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Reviewed Shown</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? `${topUps.length}${hasMore ? '+' : ''}` : '—' }}
          </div>
          <p v-if="loaded" class="text-[11px] text-neutral-500 mt-0.5 tabular-nums">
            {{ uniqueDriversCount }} {{ uniqueDriversCount === 1 ? 'driver' : 'drivers' }}
          </p>
        </div>
      </template>

      <template v-else-if="statusFilter === 'approved'">
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Approved Shown</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? `${approvedRecords.length}${hasMore ? '+' : ''}` : '—' }}
          </div>
        </div>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Credits Added</span>
          <div class="text-xl font-bold font-mono tabular-nums text-emerald-700 mt-1">
            {{ loaded ? `+${formatCredits(approvedCredits)}` : '—' }}
          </div>
        </div>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Drivers Credited</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? uniqueDriversCount : '—' }}
          </div>
        </div>
      </template>

      <template v-else>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Rejected Shown</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? `${rejectedRecords.length}${hasMore ? '+' : ''}` : '—' }}
          </div>
        </div>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Declined Amount</span>
          <div class="text-xl font-bold font-mono tabular-nums text-rose-700 mt-1">
            {{ loaded ? formatPhp(rejectedAmount) : '—' }}
          </div>
        </div>
        <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
          <span class="text-xs font-medium text-neutral-500">Affected Drivers</span>
          <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
            {{ loaded ? uniqueDriversCount : '—' }}
          </div>
        </div>
      </template>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between"
      >
        <SearchField
          v-model="searchQuery"
          placeholder="Search top-up ID, driver, phone, bank reference..."
          aria-label="Search top-up history"
          class="lg:w-96"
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
            class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportHistoryCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="min-w-[980px] w-full text-left text-xs"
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
              <th class="py-3 px-4">Decision &amp; Reviewer</th>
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
                <button
                  type="button"
                  class="font-semibold text-neutral-900 hover:underline text-left cursor-pointer"
                  :title="`Filter history for ${topUp.driverName}`"
                  @click="filterByDriver(topUp)"
                >
                  {{ topUp.driverName }}
                </button>
                <div class="text-[11px] font-mono text-neutral-500">
                  {{ topUp.driverPhone || '—' }} ·
                  <span :class="topUp.driverBalance < 0 ? 'text-rose-700 font-semibold' : ''">
                    {{ formatCredits(topUp.driverBalance) }}
                  </span>
                </div>
              </td>
              <td class="py-3 px-4">
                <div class="font-mono font-bold tabular-nums text-neutral-900">
                  {{ formatPhp(topUp.amount) }}
                </div>
                <div
                  class="text-[11px] font-mono"
                  :class="topUp.status === 'approved' ? 'text-emerald-700' : 'text-neutral-500'"
                >
                  {{
                    topUp.status === 'approved' ? `+${formatCredits(topUp.amount)}` : 'Not credited'
                  }}
                </div>
              </td>
              <td class="py-3 px-4 font-mono text-neutral-700 max-w-44 min-w-0 break-all">
                {{ topUp.payerReference || '—' }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="TOP_UP_STATUS_LABELS[topUp.status]"
                  :tone="topUpStatusTone(topUp.status)"
                />
              </td>
              <td class="py-3 px-4 max-w-xs">
                <div
                  v-if="topUp.status === 'rejected'"
                  class="text-rose-800 font-medium line-clamp-2"
                  :title="topUp.rejectionReason || 'No reason recorded'"
                >
                  {{ topUp.rejectionReason || 'No reason recorded' }}
                </div>
                <div v-else class="text-emerald-800 font-medium">Credits added to driver</div>
                <div class="text-[11px] text-neutral-500 mt-0.5">
                  {{ topUp.reviewerName || 'An admin'
                  }}{{ topUp.reviewedAt ? ` · ${formatTimestamp(topUp.reviewedAt)}` : '' }}
                </div>
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  type="button"
                  class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 font-semibold text-xs cursor-pointer press"
                  @click="openDetails(topUp)"
                >
                  View
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="7"
              :loading="searching || (loading && !loaded)"
              :icon="searchQuery.trim() ? 'lucide:search-x' : 'lucide:history'"
              :title="emptyTitle"
              :description="searching || (loading && !loaded) ? undefined : emptyDescription"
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
      :open="Boolean(inspected)"
      :title="inspected ? `Top-up ${inspected.reference}` : ''"
      :subtitle="
        inspected
          ? `${inspected.driverName}${inspected.driverPhone ? ` (${inspected.driverPhone})` : ''} · ${formatPhp(inspected.amount)}`
          : undefined
      "
      size="lg"
      close-label="Close"
      @update:open="!$event && closeDetails()"
    >
      <div v-if="inspected" class="space-y-4 text-xs">
        <div
          class="p-3 border rounded-lg space-y-1.5"
          :class="
            inspected.status === 'approved'
              ? 'bg-emerald-50/70 border-emerald-200'
              : 'bg-rose-50/80 border-rose-200'
          "
        >
          <div class="flex flex-wrap items-center justify-between gap-2">
            <StatusBadge
              :label="TOP_UP_STATUS_LABELS[inspected.status]"
              :tone="topUpStatusTone(inspected.status)"
            />
            <span class="text-[11px] text-neutral-600">
              {{ inspected.reviewerName || 'An admin'
              }}{{ inspected.reviewedAt ? ` · ${formatTimestamp(inspected.reviewedAt)}` : '' }}
            </span>
          </div>
          <p v-if="inspected.status === 'approved'" class="text-emerald-900 font-medium">
            Added {{ formatCredits(inspected.amount) }} to {{ inspected.driverName }}.
          </p>
          <p v-else class="text-rose-900 font-medium">
            {{ inspected.rejectionReason || 'No rejection reason recorded.' }}
          </p>
        </div>

        <dl class="grid grid-cols-2 sm:grid-cols-4 gap-3">
          <div>
            <dt class="text-[11px] text-neutral-500">Credits</dt>
            <dd class="font-mono font-bold text-neutral-900">
              {{ formatCredits(inspected.amount) }}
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
              class="font-mono"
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

        <DocumentPreviewPane
          :url="proof.url.value"
          :loading="proof.loading.value"
          :error="proof.error.value"
          :alt="`Payment screenshot for ${inspected.reference}`"
          loading-text="Opening screenshot…"
          @retry="proof.open(inspected.id)"
        />
      </div>

      <template #footer>
        <div v-if="inspected" class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            type="button"
            class="px-3 py-2 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold cursor-pointer press"
            @click="filterByDriver(inspected)"
          >
            Filter driver history
          </button>
          <button
            type="button"
            class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
            @click="closeDetails"
          >
            Close
          </button>
        </div>
      </template>
    </ModalDialog>
  </div>
</template>
