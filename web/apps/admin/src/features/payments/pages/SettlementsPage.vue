<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRouter } from 'vue-router'
import {
  BaseSelect,
  BookingIdCell,
  EmptyTableRow,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  useDataTable,
} from '@/shared'
import {
  CASH_OUTCOME_LABELS,
  cashOutcomeTone,
  SETTLEMENT_STATE_LABELS,
  settlementStateTone,
  useSettlements,
  type CashOutcome,
  type SettlementState,
} from '@/features/payments'

const router = useRouter()
const searchQuery = ref('')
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
const outcomeFilter = ref<'all' | CashOutcome>('all')
const stateFilter = ref<'all' | SettlementState>('needs_review')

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

const paidSettlements = computed(() => settlements.value.filter((item) => item.state === 'settled'))
const totalPaidCentavos = computed(() =>
  paidSettlements.value.reduce((sum, item) => sum + item.grossFareCentavos, 0),
)
const totalShortfallCentavos = computed(() =>
  pendingSettlements.value.reduce((sum, item) => sum + item.shortfallCentavos, 0),
)
const totalCommissionCentavos = computed(() =>
  paidSettlements.value.reduce((sum, item) => sum + item.commissionCentavos, 0),
)

function resetFilters() {
  searchQuery.value = ''
  outcomeFilter.value = 'all'
  stateFilter.value = 'all'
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
  <div class="space-y-6">
    <PageHeader
      title="Cash Settlements"
      description="Cash collected on each trip. Completed trips without confirmed payment need a decision."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-1 sm:grid-cols-3 gap-4" :aria-busy="loading && !loaded">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Fares Paid</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalPaidCentavos) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500 tabular-nums">
          Unconfirmed Cash ({{ loaded ? pendingSettlements.length : '—' }})
        </span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalShortfallCentavos) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Commission Earned</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalCommissionCentavos) : '—' }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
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
            class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="min-w-[920px] w-full text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Settlement &amp; Trip</th>
              <th class="py-3 px-4">Driver &amp; Rider</th>
              <th class="py-3 px-4">Fare</th>
              <th class="py-3 px-4">Unpaid</th>
              <th class="py-3 px-4">Commission</th>
              <th class="py-3 px-4">Cash</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="record in paginatedItems"
              :key="record.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4">
                <div class="font-mono font-bold text-neutral-900">{{ record.id }}</div>
                <div
                  class="flex flex-wrap items-center gap-1 text-[11px] font-mono text-neutral-500"
                >
                  <BookingIdCell :booking-id="record.tripId" label="Booking ID" />
                  <span>· {{ formatTimestamp(record.completedAt || record.recordedAt) }}</span>
                </div>
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ record.driverName }}</div>
                <div class="text-[11px] text-neutral-500">Rider: {{ record.passengerName }}</div>
              </td>
              <td class="py-3 px-4 font-mono font-bold tabular-nums text-neutral-900">
                {{ formatCentavos(record.grossFareCentavos) }}
              </td>
              <td class="py-3 px-4 font-mono tabular-nums text-neutral-900">
                {{ formatCentavos(record.shortfallCentavos) }}
              </td>
              <td class="py-3 px-4 font-mono tabular-nums text-neutral-700">
                {{ formatCentavos(record.commissionCentavos) }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="CASH_OUTCOME_LABELS[record.cashOutcome]"
                  :tone="cashOutcomeTone(record.cashOutcome)"
                />
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="SETTLEMENT_STATE_LABELS[record.state]"
                  :tone="settlementStateTone(record.state)"
                />
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  type="button"
                  class="px-3 py-1.5 rounded-lg font-semibold text-xs cursor-pointer press"
                  :class="
                    record.state === 'needs_review'
                      ? 'bg-neutral-900 hover:bg-neutral-800 text-white'
                      : 'border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800'
                  "
                  @click="router.push(`/payments/settlements/${record.settlementId}`)"
                >
                  {{ record.state === 'needs_review' ? 'Review' : 'View' }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="8"
              :loading="searching || (loading && !loaded)"
              :icon="
                stateFilter === 'needs_review' && !searchQuery && outcomeFilter === 'all'
                  ? 'lucide:check-circle-2'
                  : 'lucide:search-x'
              "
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
                  : 'Change the filters to see other settlements.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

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
