<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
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
  DataTable,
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
  isInteractiveTarget,
  useDataTable,
  useToast,
  useUrlQuery,
} from '@/shared'

const VALID_STATUSES: readonly ('all' | TripStatus)[] = [
  'all',
  'Completed',
  'In Progress',
  'Dispatching',
  'Cancelled',
]

const { tripStatusTone } = useTrips()

const searchQuery = useUrlQuery('q', '')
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

const filterStatus = useUrlQuery<'all' | TripStatus>('status', 'all', (raw) =>
  VALID_STATUSES.includes(raw as 'all' | TripStatus) ? (raw as 'all' | TripStatus) : 'all',
)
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
  initialPageSize: 10,
  resetDeps: [searchQuery, filterStatus],
  sortAccessors: {
    passenger: (trip) => trip.rider,
    driver: (trip) => trip.driver,
    fare: (trip) => trip.fareCentavos,
    requested: (trip) => trip.requestedAt,
  },
})

function openTripRow(event: Event, trip: TripRecord) {
  if (isInteractiveTarget(event)) return
  selectedTrip.value = trip
}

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
  <div class="space-y-5">
    <PageHeader title="All Trips" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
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
            class="h-8 px-3 rounded-lg bg-white border border-neutral-200 text-xs font-medium text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="handleExport"
          >
            Export
          </button>
        </div>
      </div>

      <DataTable :aria-busy="searching || (loading && !loaded)">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Booking ID</th>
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
            <th class="py-2.5 px-4">Route</th>
            <SortableHeader
              label="Trip Fare"
              align="end"
              :direction="getSortDirection('fare')"
              @sort="toggleSort('fare')"
            />
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="trip in paginatedTrips"
            :key="trip.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openTripRow($event, trip)"
          >
            <td class="py-3 px-4 whitespace-nowrap">
              <BookingIdCell :booking-id="trip.id" />
            </td>
            <td data-label="Requested" class="py-3 px-4 text-neutral-600">
              {{ formatTimestamp(trip.requestedAt) }}
            </td>
            <td data-label="Rider" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ trip.rider }}</div>
              <div class="text-[11px] text-neutral-500 tabular-nums">{{ trip.riderPhone }}</div>
            </td>
            <td data-label="Driver & Unit" class="py-3 px-4">
              <div class="font-medium text-neutral-800">{{ trip.driver ?? 'Unassigned' }}</div>
              <div class="flex flex-wrap items-center gap-x-1.5 text-[11px] text-neutral-500">
                <span>{{ trip.vehicleModel }}</span>
                <span v-if="trip.plateNumber" class="font-mono">{{ trip.plateNumber }}</span>
              </div>
            </td>
            <td
              data-label="Route"
              data-wide
              class="py-3 px-4 max-w-48 2xl:max-w-xs truncate"
              :title="`${trip.pickup} to ${trip.dropoff}`"
            >
              <div class="truncate text-neutral-800 font-medium">{{ trip.pickup }}</div>
              <div class="truncate text-[11px] text-neutral-500">→ {{ trip.dropoff }}</div>
            </td>
            <td
              data-label="Trip Fare"
              class="py-3 px-4 text-end font-semibold text-neutral-900 tabular-nums"
            >
              {{ formatCentavos(trip.fareCentavos) }}
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="trip.status !== 'Completed'"
                :label="trip.status"
                :tone="tripStatusTone(trip.status)"
              />
              <span v-else class="text-neutral-600">Completed</span>
              <div v-if="trip.status === 'In Progress'" class="text-[11px] text-neutral-500 mt-0.5">
                {{ trip.stage }}
              </div>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button type="button" class="row-action press gap-1" @click="selectedTrip = trip">
                <span>View Details</span>
                <Icon
                  icon="lucide:chevron-right"
                  class="text-xs text-neutral-400"
                  aria-hidden="true"
                />
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedTrips.length === 0"
            :colspan="8"
            :loading="searching || (loading && !loaded)"
            :title="
              searching || (loading && !loaded)
                ? 'Loading trips…'
                : hasActiveFilters
                  ? 'No trips match these filters'
                  : 'No trips recorded yet'
            "
            :description="
              searching || (loading && !loaded) || hasActiveFilters
                ? undefined
                : 'Booked passenger trips appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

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
