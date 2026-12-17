<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  BaseSelect,
  EmptyTableRow,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  useDataTable,
} from '@/shared'
import { useDriverEarnings } from '@/features/payments'

const { earnings, hasMore, loaded, loading, error, refresh } = useDriverEarnings()

const searchQuery = ref('')
const activityFilter = ref<'all' | 'active' | 'unconfirmed'>('active')

const filteredEarnings = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return earnings.value.filter((row) => {
    const matchesQuery =
      !query ||
      row.name.toLowerCase().includes(query) ||
      row.id.toLowerCase().includes(query) ||
      row.phone.toLowerCase().includes(query) ||
      row.plateNumber.toLowerCase().includes(query)
    const matchesActivity =
      activityFilter.value === 'all' ||
      (activityFilter.value === 'active' && row.completedTrips > 0) ||
      (activityFilter.value === 'unconfirmed' && row.unconfirmedTrips > 0)
    return matchesQuery && matchesActivity
  })
})

const hasActiveFilters = computed(
  () => searchQuery.value.trim().length > 0 || activityFilter.value !== 'all',
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredEarnings, {
  initialPageSize: 10,
  resetDeps: [searchQuery, activityFilter],
})

const totalGrossCentavos = computed(() =>
  filteredEarnings.value.reduce((sum, row) => sum + row.grossPaidCentavos, 0),
)
const totalCommissionCentavos = computed(() =>
  filteredEarnings.value.reduce((sum, row) => sum + row.commissionPaidCentavos, 0),
)
const totalPayoutCentavos = computed(() =>
  filteredEarnings.value.reduce((sum, row) => sum + row.payoutPaidCentavos, 0),
)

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
  <div class="space-y-6">
    <PageHeader
      title="Driver Earnings"
      description="Fares, commission and take-home for each driver, from trips with confirmed cash."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-1 sm:grid-cols-3 gap-4" :aria-busy="loading && !loaded">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Fares Paid</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalGrossCentavos) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Commission</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalCommissionCentavos) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Driver Take-Home</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalPayoutCentavos) : '—' }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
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
            class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table class="min-w-[900px] w-full text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4 text-right">Trips</th>
              <th class="py-3 px-4 text-right">Fares Paid</th>
              <th class="py-3 px-4 text-right">Commission</th>
              <th class="py-3 px-4 text-right">Take-Home</th>
              <th class="py-3 px-4">Unconfirmed</th>
              <th class="py-3 px-4">Last Trip</th>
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
                <div class="text-[11px] font-mono text-neutral-500">
                  {{ [row.id, row.plateNumber].filter(Boolean).join(' · ') }}
                </div>
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums text-neutral-700">
                {{ row.paidTrips }} / {{ row.completedTrips }}
              </td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
                {{ formatCentavos(row.grossPaidCentavos) }}
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums text-neutral-700">
                {{ formatCentavos(row.commissionPaidCentavos) }}
              </td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
                {{ formatCentavos(row.payoutPaidCentavos) }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  v-if="row.unconfirmedTrips > 0"
                  :label="`${row.unconfirmedTrips} · ${formatCentavos(row.unconfirmedCentavos)}`"
                  tone="warning"
                />
                <span v-else class="text-neutral-400">None</span>
              </td>
              <td class="py-3 px-4 text-neutral-600">
                {{ formatTimestamp(row.lastTripAt) || 'No trips yet' }}
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="7"
              :loading="loading && !loaded"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:banknote'"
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
                    ? 'Change the filters to see other drivers.'
                    : 'Confirmed cash trip earnings will appear here automatically.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredEarnings.length"
        :items-per-page="itemsPerPage"
      />
      <p v-if="hasMore" class="px-4 pb-3 text-[11px] text-neutral-500">
        Showing the 200 most recently active drivers.
      </p>
    </div>
  </div>
</template>
