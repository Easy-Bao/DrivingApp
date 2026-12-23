<script setup lang="ts">
import { computed, ref } from 'vue'
import { MotionConfig, motion } from 'motion-v'
import {
  FleetDistributionCard,
  TripVolumeChart,
  useOverviewMetrics,
  type DashboardTimeframe,
} from '@/features/dashboard'
import { TripDetailsModal, useTrips, type TripRecord, type TripStatus } from '@/features/trips'
import {
  BaseSelect,
  BookingIdCell,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  SegmentedToggle,
  StatusBadge,
  TablePagination,
  formatCentavos,
  useDataTable,
} from '@/shared'

const timeframe = ref<DashboardTimeframe>('today')
const {
  activeDataset,
  hasData,
  totalTrips,
  totalRevenuePhp,
  kpis,
  loading,
  error,
  updatedAt,
  refresh,
} = useOverviewMetrics(timeframe)

const updatedLabel = computed(() =>
  updatedAt.value
    ? `Updated ${updatedAt.value.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}`
    : '',
)

const timeframeOptions = [
  { label: 'Today', value: 'today' },
  { label: '7 Days', value: '7d' },
  { label: '30 Days', value: '30d' },
] as const

const {
  trips,
  loading: tripsLoading,
  loaded: tripsLoaded,
  error: tripsError,
  refresh: refreshTrips,
  tripStatusTone,
} = useTrips()
const statusFilter = ref<'all' | TripStatus>('all')
const selectedTrip = ref<TripRecord | null>(null)

const filteredTrips = computed(() => {
  if (statusFilter.value === 'all') return trips.value
  return trips.value.filter((trip) => trip.status === statusFilter.value)
})

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedTrips,
} = useDataTable(filteredTrips, {
  initialPageSize: 5,
  resetDeps: [statusFilter],
})
</script>

<template>
  <MotionConfig reducedMotion="user">
    <div class="space-y-6">
      <PageHeader
        title="Overview"
        description="Monitor dispatch volume, fleet activity, and trip fare performance."
      >
        <template #actions>
          <SegmentedToggle
            v-model="timeframe"
            aria-label="Dashboard timeframe"
            :options="timeframeOptions"
          />
        </template>
      </PageHeader>

      <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

      <p v-if="updatedLabel" class="text-xs text-neutral-500 -mt-3" aria-live="polite">
        {{ updatedLabel }} · refreshes every 30 seconds
      </p>

      <div
        class="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-3 sm:gap-4"
        :aria-busy="loading && !hasData"
      >
        <div
          v-for="(kpi, index) in kpis"
          :key="kpi.key"
          class="p-5 flex flex-col gap-3"
          :class="index === 0 ? 'surface-hero' : 'surface-card'"
        >
          <div class="flex items-center justify-between gap-2">
            <span
              class="text-[13px] font-medium"
              :class="index === 0 ? 'text-neutral-400' : 'text-neutral-500'"
            >
              {{ kpi.label }}
            </span>
            <span
              v-if="hasData && kpi.change"
              class="text-xs font-semibold tabular-nums"
              :class="
                kpi.change.startsWith('-')
                  ? index === 0
                    ? 'text-rose-100'
                    : 'text-rose-700'
                  : index === 0
                    ? 'text-emerald-100'
                    : 'text-emerald-700'
              "
            >
              {{ kpi.change }}
            </span>
          </div>
          <motion.div
            :key="`${timeframe}-${kpi.value}`"
            :initial="{ opacity: 0, y: 4 }"
            :animate="{ opacity: 1, y: 0 }"
            :transition="{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }"
          >
            <div
              class="text-[26px] sm:text-[28px] font-semibold tracking-tight leading-none tabular-nums"
              :class="index === 0 ? 'text-white' : 'text-neutral-950'"
            >
              {{ hasData ? kpi.value : '—' }}
            </div>
            <div
              class="text-xs mt-2"
              :class="index === 0 ? 'text-neutral-400' : 'text-neutral-500'"
            >
              {{ kpi.comparisonLabel }}
            </div>
          </motion.div>
        </div>
      </div>

      <div class="grid grid-cols-1 xl:grid-cols-2 gap-4">
        <TripVolumeChart
          :series="activeDataset.series"
          :total-trips="totalTrips"
          :total-revenue-php="totalRevenuePhp"
        />
        <FleetDistributionCard
          :total-trips="totalTrips"
          :booking-mix="activeDataset.bookingMix"
          :status-mix="activeDataset.statusMix"
        />
      </div>

      <div class="surface-card overflow-hidden">
        <div
          class="p-4 sm:p-5 border-b border-neutral-100 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
        >
          <div class="flex items-center gap-2">
            <h2 class="font-semibold text-sm text-neutral-900">Recent Trip Dispatches</h2>
            <span
              class="rounded-full bg-neutral-100 px-2 py-0.5 text-[11px] font-semibold text-neutral-600 tabular-nums"
            >
              {{ tripsLoaded ? filteredTrips.length : '—' }}
            </span>
          </div>

          <div class="flex flex-wrap items-center gap-3">
            <BaseSelect
              v-model="statusFilter"
              aria-label="Filter recent dispatches by status"
              :options="[
                { label: 'All Statuses', value: 'all' },
                { label: 'In Progress', value: 'In Progress' },
                { label: 'Dispatching', value: 'Dispatching' },
                { label: 'Completed', value: 'Completed' },
                { label: 'Cancelled', value: 'Cancelled' },
              ]"
            />
            <RouterLink
              to="/trips/all"
              class="h-8 px-3 inline-flex items-center rounded-lg text-xs font-semibold text-neutral-700 hover:bg-neutral-100 hover:text-neutral-900 transition-colors shrink-0"
            >
              View all trips
            </RouterLink>
          </div>
        </div>

        <div v-if="tripsError" class="p-4 border-b border-neutral-100">
          <LoadErrorBanner :message="tripsError" :retrying="tripsLoading" @retry="refreshTrips()" />
        </div>

        <div class="overflow-x-auto" :aria-busy="tripsLoading && !tripsLoaded">
          <table class="w-full min-w-[780px] text-left text-xs">
            <thead
              class="bg-neutral-50 text-neutral-500 border-b border-neutral-100 uppercase font-semibold"
            >
              <tr>
                <th class="py-3 px-4">Booking ID</th>
                <th class="py-3 px-4">Passenger</th>
                <th class="py-3 px-4">Driver</th>
                <th class="py-3 px-4">Route</th>
                <th class="py-3 px-4">Trip Fare</th>
                <th class="py-3 px-4">Status</th>
                <th class="py-3 px-4 text-right">Action</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-neutral-100 text-neutral-700">
              <tr
                v-for="trip in paginatedTrips"
                :key="trip.id"
                class="hover:bg-neutral-50/60 transition-colors"
              >
                <td class="py-3.5 px-4 whitespace-nowrap">
                  <BookingIdCell :booking-id="trip.id" />
                </td>
                <td class="py-3.5 px-4 font-medium text-neutral-900">{{ trip.rider }}</td>
                <td class="py-3.5 px-4">{{ trip.driver ?? 'Unassigned' }}</td>
                <td
                  class="py-3.5 px-4 text-neutral-500 max-w-xs truncate"
                  :title="`${trip.pickup} → ${trip.dropoff}`"
                >
                  {{ trip.pickup }} → {{ trip.dropoff }}
                </td>
                <td class="py-3.5 px-4 font-mono font-semibold text-neutral-900 tabular-nums">
                  {{ formatCentavos(trip.fareCentavos) }}
                </td>
                <td class="py-3.5 px-4">
                  <StatusBadge :label="trip.status" :tone="tripStatusTone(trip.status)" />
                </td>
                <td class="py-3.5 px-4 text-right whitespace-nowrap">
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
                :colspan="7"
                :loading="tripsLoading && !tripsLoaded"
                :illustration="statusFilter === 'all' ? 'emptyList' : 'search'"
                :title="
                  tripsLoading && !tripsLoaded
                    ? 'Loading recent dispatches…'
                    : statusFilter === 'all'
                      ? 'No recent dispatches yet'
                      : 'No dispatches match the selected status'
                "
                :description="
                  tripsLoading && !tripsLoaded
                    ? undefined
                    : statusFilter === 'all'
                      ? 'New passenger rides will appear here as they are booked.'
                      : 'Try selecting another status filter or reset to view all dispatches.'
                "
                :show-reset="statusFilter !== 'all'"
                @reset="statusFilter = 'all'"
              />
            </tbody>
          </table>
        </div>

        <TablePagination
          v-model:current-page="currentPage"
          :total-items="filteredTrips.length"
          :items-per-page="itemsPerPage"
        />
      </div>

      <TripDetailsModal :trip="selectedTrip" @close="selectedTrip = null" />
    </div>
  </MotionConfig>
</template>
