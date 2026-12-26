<script setup lang="ts">
import { computed } from 'vue'
import {
  BaseSelect,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  useDataTable,
  useUrlQuery,
} from '@/shared'
import { useDriverEarnings } from '@/features/payments'

const searchQuery = useUrlQuery('q', '')

const {
  earnings,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
  loaded,
  loading,
  error,
  refresh,
} = useDriverEarnings({ search: searchQuery })

const activityFilter = useUrlQuery<'all' | 'active' | 'unconfirmed'>('activity', 'active', (raw) =>
  raw === 'all' || raw === 'active' || raw === 'unconfirmed' ? raw : 'active',
)

const filteredEarnings = computed(() =>
  earnings.value.filter(
    (row) =>
      activityFilter.value === 'all' ||
      (activityFilter.value === 'active' && row.completedTrips > 0) ||
      (activityFilter.value === 'unconfirmed' && row.unconfirmedTrips > 0),
  ),
)

const hasActiveFilters = computed(
  () => searchQuery.value.trim().length > 0 || activityFilter.value !== 'all',
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredEarnings, {
  initialPageSize: 10,
  resetDeps: [searchQuery, activityFilter],
})

function resetFilters() {
  searchQuery.value = ''
  activityFilter.value = 'all'
}

function exportCsv() {
  exportToCsv(
    'easyride-driver-earnings',
    [
      'Driver ID',
      'Driver',
      'Plate',
      'Completed Trips',
      'Paid Trips',
      'Fares Paid PHP',
      'Commission PHP',
      'Driver Earnings PHP',
      'Unconfirmed Trips',
      'Unconfirmed PHP',
    ],
    filteredEarnings.value.map((row) => [
      row.id,
      row.name,
      row.plateNumber,
      row.completedTrips,
      row.paidTrips,
      (row.grossPaidCentavos / 100).toFixed(2),
      (row.commissionPaidCentavos / 100).toFixed(2),
      (row.payoutPaidCentavos / 100).toFixed(2),
      row.unconfirmedTrips,
      (row.unconfirmedCentavos / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Driver Earnings" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <SearchField
          v-model="searchQuery"
          placeholder="Search driver, ID, phone or plate..."
          aria-label="Search driver earnings"
          class="md:w-80"
        />
        <div class="flex flex-wrap items-center gap-2">
          <BaseSelect
            v-model="activityFilter"
            aria-label="Filter drivers by trip activity"
            :options="[
              { label: 'All Drivers', value: 'all' },
              { label: 'With Trips', value: 'active' },
              { label: 'Unconfirmed Cash', value: 'unconfirmed' },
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
            :disabled="filteredEarnings.length === 0"
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4 text-end">Trips</th>
            <th class="py-2.5 px-4 text-end">Fares Paid</th>
            <th class="py-2.5 px-4 text-end">Commission</th>
            <th class="py-2.5 px-4 text-end">Take-Home</th>
            <th class="py-2.5 px-4">Unconfirmed</th>
            <th class="py-2.5 px-4">Last Trip</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="row in paginatedItems"
            :key="row.id"
            class="hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ row.name }}</div>
              <div
                class="flex flex-wrap items-center gap-x-2 text-[11px] font-mono text-neutral-500"
              >
                <span>{{ row.id }}</span>
                <span v-if="row.plateNumber">{{ row.plateNumber }}</span>
              </div>
            </td>
            <td data-label="Trips" class="py-3 px-4 text-end tabular-nums text-neutral-700">
              {{ row.paidTrips }} / {{ row.completedTrips }}
            </td>
            <td
              data-label="Fares Paid"
              class="py-3 px-4 text-end font-semibold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.grossPaidCentavos) }}
            </td>
            <td data-label="Commission" class="py-3 px-4 text-end tabular-nums text-neutral-700">
              {{ formatCentavos(row.commissionPaidCentavos) }}
            </td>
            <td
              data-label="Take-Home"
              class="py-3 px-4 text-end font-semibold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.payoutPaidCentavos) }}
            </td>
            <td data-label="Unconfirmed" class="py-3 px-4">
              <StatusBadge
                v-if="row.unconfirmedTrips > 0"
                :label="`${row.unconfirmedTrips} (${formatCentavos(row.unconfirmedCentavos)})`"
                tone="warning"
              />
              <span v-else class="text-neutral-400">None</span>
            </td>
            <td data-label="Last Trip" class="py-3 px-4 text-neutral-600">
              {{ formatTimestamp(row.lastTripAt) || 'No trips yet' }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="7"
            :loading="loading && !loaded"
            :title="
              loading && !loaded
                ? 'Loading driver earnings…'
                : hasActiveFilters
                  ? 'No matching drivers'
                  : 'No driver earnings yet'
            "
            :description="
              loading && !loaded
                ? undefined
                : hasActiveFilters
                  ? undefined
                  : 'Confirmed cash trip earnings appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredEarnings.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="earnings.length"
        noun="drivers"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
