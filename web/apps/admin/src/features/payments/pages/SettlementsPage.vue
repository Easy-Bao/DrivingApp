<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import {
  BaseSelect,
  BookingIdCell,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatTile,
  StatusBadge,
  TablePagination,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useUrlQuery,
} from '@/shared'
import {
  CASH_OUTCOME_LABELS,
  cashOutcomeTone,
  SETTLEMENT_STATE_LABELS,
  settlementStateTone,
  useSettlements,
  type CashOutcome,
  type SettlementRecord,
  type SettlementState,
} from '@/features/payments'

const VALID_OUTCOMES: readonly ('all' | CashOutcome)[] = [
  'all',
  'paid',
  'partial',
  'refused',
  'unpaid',
  'disputed',
]
const VALID_STATES: readonly ('all' | SettlementState)[] = [
  'all',
  'needs_review',
  'settled',
  'reconciled',
  'waived',
  'cancelled',
]

const router = useRouter()
const searchQuery = useUrlQuery('q', '')
const {
  settlements,
  pendingSettlements,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
} = useSettlements({ search: searchQuery })

const outcomeFilter = useUrlQuery<'all' | CashOutcome>('cash', 'all', (raw) =>
  VALID_OUTCOMES.includes(raw as 'all' | CashOutcome) ? (raw as 'all' | CashOutcome) : 'all',
)
const stateFilter = useUrlQuery<'all' | SettlementState>('state', 'needs_review', (raw) =>
  VALID_STATES.includes(raw as 'all' | SettlementState)
    ? (raw as 'all' | SettlementState)
    : 'needs_review',
)

const filteredSettlements = computed(() => {
  return settlements.value.filter((record) => {
    const matchesOutcome =
      outcomeFilter.value === 'all' || record.cashOutcome === outcomeFilter.value
    const matchesState = stateFilter.value === 'all' || record.state === stateFilter.value
    return matchesOutcome && matchesState
  })
})

const hasActiveFilters = computed(
  () =>
    searchQuery.value.trim().length > 0 ||
    outcomeFilter.value !== 'all' ||
    stateFilter.value !== 'all',
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredSettlements, {
  initialPageSize: 10,
  resetDeps: [searchQuery, outcomeFilter, stateFilter],
})

const totalShortfallCentavos = computed(() =>
  pendingSettlements.value.reduce((sum, item) => sum + item.shortfallCentavos, 0),
)

function resetFilters() {
  searchQuery.value = ''
  outcomeFilter.value = 'all'
  stateFilter.value = 'all'
}

function openSettlementRow(event: Event, record: SettlementRecord) {
  if (isInteractiveTarget(event)) return
  void router.push(`/payments/settlements/${record.settlementId}`)
}

function exportCsv() {
  exportToCsv(
    'easyride-cash-settlements',
    [
      'Settlement',
      'Trip',
      'Driver',
      'Rider',
      'Fare PHP',
      'Commission PHP',
      'Driver Payout PHP',
      'Unpaid PHP',
      'Cash',
      'Status',
    ],
    filteredSettlements.value.map((record) => [
      record.id,
      record.tripId,
      record.driverName,
      record.passengerName,
      (record.grossFareCentavos / 100).toFixed(2),
      (record.commissionCentavos / 100).toFixed(2),
      (record.driverPayoutCentavos / 100).toFixed(2),
      (record.shortfallCentavos / 100).toFixed(2),
      CASH_OUTCOME_LABELS[record.cashOutcome],
      SETTLEMENT_STATE_LABELS[record.state],
    ]),
  )
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Cash Settlements" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div
      v-if="!loaded || pendingSettlements.length > 0"
      class="stat-grid max-w-xs"
      :aria-busy="loading && !loaded"
    >
      <StatTile
        :label="`Unconfirmed Cash (${loaded ? pendingSettlements.length : '—'})`"
        :value="loaded ? formatCentavos(totalShortfallCentavos) : '—'"
        :tone="loaded && totalShortfallCentavos > 0 ? 'danger' : undefined"
      />
    </div>

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <SearchField
          v-model="searchQuery"
          placeholder="Search settlement, trip, driver, rider..."
          aria-label="Search cash settlements"
          class="md:w-80"
        />

        <div class="flex flex-wrap items-center gap-2">
          <BaseSelect
            v-model="outcomeFilter"
            aria-label="Filter by cash outcome"
            :options="[
              { label: 'All Cash Outcomes', value: 'all' },
              { label: 'Paid', value: 'paid' },
              { label: 'Partly Paid', value: 'partial' },
              { label: 'Refused', value: 'refused' },
              { label: 'Not Confirmed', value: 'unpaid' },
              { label: 'Disputed', value: 'disputed' },
            ]"
          />
          <BaseSelect
            v-model="stateFilter"
            aria-label="Filter by settlement status"
            :options="[
              { label: 'All Statuses', value: 'all' },
              { label: 'Needs Review', value: 'needs_review' },
              { label: 'Settled', value: 'settled' },
              { label: 'Reconciled', value: 'reconciled' },
              { label: 'Waived', value: 'waived' },
              { label: 'Cancelled Trip', value: 'cancelled' },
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
            :disabled="filteredSettlements.length === 0"
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <DataTable :aria-busy="searching || (loading && !loaded)">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Settlement &amp; Trip</th>
            <th class="py-2.5 px-4">Driver &amp; Rider</th>
            <th class="py-2.5 px-4 text-end">Fare</th>
            <th class="py-2.5 px-4 text-end">Unpaid</th>
            <th class="py-2.5 px-4 text-end">Commission</th>
            <th class="py-2.5 px-4">Cash</th>
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="record in paginatedItems"
            :key="record.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openSettlementRow($event, record)"
          >
            <td class="py-3 px-4">
              <div class="font-mono font-semibold text-neutral-900">{{ record.id }}</div>
              <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
                <BookingIdCell :booking-id="record.tripId" label="Booking ID" />
                <span>{{ formatTimestamp(record.completedAt || record.recordedAt) }}</span>
              </div>
            </td>
            <td data-label="Driver &amp; Rider" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ record.driverName }}</div>
              <div class="text-[11px] text-neutral-500">Rider: {{ record.passengerName }}</div>
            </td>
            <td
              data-label="Fare"
              class="py-3 px-4 text-end font-semibold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(record.grossFareCentavos) }}
            </td>
            <td data-label="Unpaid" class="py-3 px-4 text-end tabular-nums text-neutral-900">
              {{ formatCentavos(record.shortfallCentavos) }}
            </td>
            <td data-label="Commission" class="py-3 px-4 text-end tabular-nums text-neutral-700">
              {{ formatCentavos(record.commissionCentavos) }}
            </td>
            <td data-label="Cash" class="py-3 px-4">
              <StatusBadge
                v-if="record.cashOutcome !== 'paid'"
                :label="CASH_OUTCOME_LABELS[record.cashOutcome]"
                :tone="cashOutcomeTone(record.cashOutcome)"
              />
              <span v-else class="text-neutral-600">{{
                CASH_OUTCOME_LABELS[record.cashOutcome]
              }}</span>
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="record.state === 'needs_review' || record.state === 'waived'"
                :label="SETTLEMENT_STATE_LABELS[record.state]"
                :tone="settlementStateTone(record.state)"
              />
              <span v-else class="text-neutral-600">{{
                SETTLEMENT_STATE_LABELS[record.state]
              }}</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button
                type="button"
                class="row-action press gap-1"
                @click="router.push(`/payments/settlements/${record.settlementId}`)"
              >
                <span>{{ record.state === 'needs_review' ? 'Review' : 'View' }}</span>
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
            :colspan="8"
            :loading="searching || (loading && !loaded)"
            :title="
              searching || (loading && !loaded)
                ? 'Loading settlements…'
                : stateFilter === 'needs_review' && !searchQuery && outcomeFilter === 'all'
                  ? 'Nothing needs review'
                  : 'No matching settlements'
            "
            :description="
              searching || (loading && !loaded)
                ? undefined
                : stateFilter === 'needs_review' && !searchQuery && outcomeFilter === 'all'
                  ? 'Completed trips without confirmed cash appear here.'
                  : undefined
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredSettlements.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="settlements.length"
        noun="settlements"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
