<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  TripDetailsModal,
  useTripList,
  useTrips,
  type TripRecord,
  type TripStatus,
} from '@/features/trips'
import {
  BaseSelect,
  BookingIdCell,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  SortableHeader,
  StatusBadge,
  TablePagination,
  ToastBanner,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  useDataTable,
  useToast,
} from '@/shared'

const {
  completedCount,
  activeCount,
  averageFareCentavos,
  completionRateLabel,
  loaded: statsLoaded,
  tripStatusTone,
} = useTrips()

const searchQuery = ref('')
const {
  trips,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
} = useTripList('all', { search: searchQuery })
const filterStatus = ref<'all' | TripStatus>('all')
const selectedTrip = ref<TripRecord | null>(null)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const hasActiveFilters = computed(() => searchQuery.value !== '' || filterStatus.value !== 'all')

function resetFilters() {
  searchQuery.value = ''
  filterStatus.value = 'all'
}

const filteredTrips = computed(() =>
  filterStatus.value === 'all'
    ? trips.value
    : trips.value.filter((trip) => trip.status === filterStatus.value),
)

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedTrips,
  toggleSort,
  getSortDirection,
} = useDataTable(filteredTrips, {
  initialPageSize: 8,
  resetDeps: [searchQuery, filterStatus],
  sortAccessors: {
    passenger: (trip) => trip.rider,
    driver: (trip) => trip.driver,
    fare: (trip) => trip.fareCentavos,
    requested: (trip) => trip.requestedAt,
  },
})

const handleExport = () => {
  if (filteredTrips.value.length === 0) {
    showToast('No matching trips to export.', 'warning')
    return
  }
  const ok = exportToCsv(
    'easyride-trips.csv',
    [
      'Booking ID',
      'Requested',
      'Rider',
      'Driver',
      'Plate',
      'Pick Up',
      'Drop Off',
      'Trip Fare (PHP)',
      'Status',
    ],
    filteredTrips.value.map((trip) => [
      trip.id,
      trip.requestedAt,
      trip.rider,
      trip.driver ?? 'Unassigned',
      trip.plateNumber ?? '',
      trip.pickup,
      trip.dropoff,
      (trip.fareCentavos / 100).toFixed(2),
      trip.status,
    ]),
  )
  showToast(
    ok ? 'Trip history exported.' : 'Unable to export trip history in this browser.',
    ok ? 'success' : 'error',
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="All Trips"
      description="Every trip with its rider, driver, route and fare. Refreshes every 15 seconds."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4" :aria-busy="!statsLoaded">
      <div class="bg-white p-4 border border-neutral-200 rounded-xl shadow-card">
        <span class="text-xs text-neutral-500 font-medium">Completed</span>
        <div class="text-xl font-bold tabular-nums text-neutral-900 mt-1">
          {{ statsLoaded ? completedCount : '—' }}
        </div>
      </div>
      <div class="bg-white p-4 border border-neutral-200 rounded-xl shadow-card">
        <span class="text-xs text-neutral-500 font-medium">Active</span>
        <div class="text-xl font-bold tabular-nums text-neutral-900 mt-1">
          {{ statsLoaded ? activeCount : '—' }}
        </div>
      </div>
      <div class="bg-white p-4 border border-neutral-200 rounded-xl shadow-card">
        <span class="text-xs text-neutral-500 font-medium">Avg Completed Fare</span>
        <div class="text-xl font-bold tabular-nums text-neutral-900 mt-1">
          {{ statsLoaded ? formatCentavos(averageFareCentavos) : '—' }}
        </div>
      </div>
      <div class="bg-white p-4 border border-neutral-200 rounded-xl shadow-card">
        <span class="text-xs text-neutral-500 font-medium">Completion Rate</span>
        <div class="text-xl font-bold tabular-nums text-neutral-900 mt-1">
          {{ statsLoaded ? completionRateLabel : '—' }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
      >
        <div class="w-full sm:w-72">
          <SearchField
            v-model="searchQuery"
            placeholder="Search booking ID, rider, driver, place..."
            aria-label="Search trips"
          />
        </div>
        <div class="flex flex-wrap items-center gap-2">
          <BaseSelect
            v-model="filterStatus"
            aria-label="Filter trips by status"
            :options="[
              { label: 'All Statuses', value: 'all' },
              { label: 'Completed', value: 'Completed' },
              { label: 'In Progress', value: 'In Progress' },
              { label: 'Dispatching', value: 'Dispatching' },
              { label: 'Cancelled', value: 'Cancelled' },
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
            :disabled="filteredTrips.length === 0"
            class="px-3 py-1.5 rounded-lg bg-white border border-neutral-300 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="handleExport"
          >
            Export
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="w-full min-w-[840px] text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Booking ID</th>
              <SortableHeader
                label="Requested"
                :direction="getSortDirection('requested')"
                @sort="toggleSort('requested')"
              />
              <SortableHeader
                label="Rider"
                :direction="getSortDirection('passenger')"
                @sort="toggleSort('passenger')"
              />
              <SortableHeader
                label="Driver & Unit"
                :direction="getSortDirection('driver')"
                @sort="toggleSort('driver')"
              />
              <th class="py-3 px-4">Route</th>
              <SortableHeader
                label="Trip Fare"
                :direction="getSortDirection('fare')"
                @sort="toggleSort('fare')"
              />
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="trip in paginatedTrips"
              :key="trip.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4 whitespace-nowrap">
                <BookingIdCell :booking-id="trip.id" />
              </td>
              <td class="py-3 px-4 whitespace-nowrap text-neutral-600">
                {{ formatTimestamp(trip.requestedAt) }}
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ trip.rider }}</div>
                <div class="text-[11px] font-mono text-neutral-500">{{ trip.riderPhone }}</div>
              </td>
              <td class="py-3 px-4">
                <div class="font-medium text-neutral-800">{{ trip.driver ?? 'Unassigned' }}</div>
                <div class="text-[11px] text-neutral-500">
                  {{ trip.vehicleModel
                  }}<template v-if="trip.plateNumber"> ({{ trip.plateNumber }})</template>
                </div>
              </td>
              <td class="py-3 px-4 max-w-xs truncate" :title="`${trip.pickup} → ${trip.dropoff}`">
                <div class="truncate text-neutral-800 font-medium">{{ trip.pickup }}</div>
                <div class="truncate text-[11px] text-neutral-500">→ {{ trip.dropoff }}</div>
              </td>
              <td class="py-3 px-4 font-mono font-bold text-neutral-900 tabular-nums">
                {{ formatCentavos(trip.fareCentavos) }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge :label="trip.status" :tone="tripStatusTone(trip.status)" />
                <div
                  v-if="trip.status === 'In Progress'"
                  class="text-[11px] text-neutral-500 mt-0.5"
                >
                  {{ trip.stage }}
                </div>
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  type="button"
                  class="text-xs text-neutral-700 hover:text-neutral-900 font-semibold cursor-pointer"
                  @click="selectedTrip = trip"
                >
                  View Details
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedTrips.length === 0"
              :colspan="8"
              :loading="searching || (loading && !loaded)"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:navigation'"
              :title="
                searching || (loading && !loaded)
                  ? 'Loading trips…'
                  : hasActiveFilters
                    ? 'No trips match these filters'
                    : 'No trips recorded yet'
              "
              :description="
                searching || (loading && !loaded)
                  ? undefined
                  : hasActiveFilters
                    ? 'Try adjusting your search query or status filter.'
                    : 'Booked passenger trips will appear here automatically.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredTrips.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="trips.length"
        noun="trips"
        @load-more="loadMore()"
      />
    </div>

    <TripDetailsModal :trip="selectedTrip" @close="selectedTrip = null" />
  </div>
</template>
