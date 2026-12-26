<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import { TripDetailsModal, useLiveDispatch, type TripRecord } from '@/features/trips'
import {
  BookingIdCell,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  StatTile,
  StatusBadge,
  formatCentavos,
  formatTimestamp,
  isInteractiveTarget,
} from '@/shared'

const {
  activeRides,
  waitingRequests,
  onlineDrivers,
  busyDriverIds,
  loaded,
  loading,
  error,
  updatedAt,
  refresh,
} = useLiveDispatch()

const selectedTrip = ref<TripRecord | null>(null)

const availableDriverCount = computed(
  () => onlineDrivers.value.filter((driver) => !busyDriverIds.value.has(driver.driverId)).length,
)

function closesIn(expiresAt: string): string {
  const now = updatedAt.value?.getTime() ?? Date.now()
  const seconds = Math.max(0, Math.round((Date.parse(expiresAt) - now) / 1000))
  return seconds >= 60 ? `${Math.ceil(seconds / 60)} min` : `${seconds}s`
}

function openRideRow(event: Event, ride: TripRecord) {
  if (isInteractiveTarget(event)) return
  selectedTrip.value = ride
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Dispatch">
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/trips/bidding"
            class="h-8 px-3 inline-flex items-center rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-xs font-medium text-neutral-700 transition-colors press"
          >
            Live Bidding
          </RouterLink>
          <RouterLink
            to="/trips/all"
            class="h-8 px-3 inline-flex items-center rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-xs font-medium text-neutral-700 transition-colors press"
          >
            All Trips
          </RouterLink>
        </div>
      </template>
    </PageHeader>

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid">
      <StatTile label="Waiting for a driver" :value="loaded ? waitingRequests.length : '—'" />
      <StatTile label="Rides underway" :value="loaded ? activeRides.length : '—'" />
      <StatTile label="Drivers online" :value="loaded ? onlineDrivers.length : '—'">
        <template v-if="loaded" #default>
          <span class="inline-flex flex-wrap items-center gap-x-2">
            <span>{{ availableDriverCount }} free</span>
            <span>{{ onlineDrivers.length - availableDriverCount }} on a trip</span>
          </span>
        </template>
      </StatTile>
    </div>

    <section aria-labelledby="waiting-heading" class="surface-card overflow-hidden">
      <div class="px-4 py-3 border-b border-neutral-100">
        <h2 id="waiting-heading" class="font-semibold text-sm text-neutral-900">
          Waiting for a Driver
        </h2>
      </div>
      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Reference</th>
            <th class="py-2.5 px-4">Rider</th>
            <th class="py-2.5 px-4">Route</th>
            <th class="py-2.5 px-4 text-end">Offer</th>
            <th class="py-2.5 px-4">Driver Offers</th>
            <th class="py-2.5 px-4">Closes In</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="request in waitingRequests"
            :key="request.id"
            class="hover:bg-neutral-50/60 transition-colors"
          >
            <td class="py-3 px-4 whitespace-nowrap">
              <BookingIdCell :booking-id="request.bookingRef" label="Booking Reference" />
            </td>
            <td data-label="Rider" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ request.passenger }}</div>
              <div class="text-[11px] text-neutral-500 tabular-nums">
                {{ request.passengerPhone }}
              </div>
            </td>
            <td
              data-wide
              data-label="Route"
              class="py-3 px-4 max-w-[260px]"
              :title="`${request.pickup} to ${request.dropoff}`"
            >
              <div class="truncate font-medium text-neutral-800">{{ request.pickup }}</div>
              <div class="truncate text-neutral-500">→ {{ request.dropoff }}</div>
            </td>
            <td
              data-label="Offer"
              class="py-3 px-4 text-end font-semibold text-neutral-900 tabular-nums"
            >
              {{ formatCentavos(request.passengerOfferCentavos) }}
            </td>
            <td data-label="Driver Offers" class="py-3 px-4 tabular-nums">
              <span>{{ request.offers.length }}</span>
              <span v-if="request.targetDriver" class="text-neutral-500 ms-2">
                asked {{ request.targetDriver }}
              </span>
            </td>
            <td data-label="Closes In" class="py-3 px-4 font-semibold tabular-nums">
              {{ closesIn(request.expiresAt) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="waitingRequests.length === 0"
            :colspan="6"
            :loading="!loaded"
            :title="loaded ? 'No rider is waiting right now.' : 'Loading requests…'"
          />
        </tbody>
      </DataTable>
    </section>

    <section aria-labelledby="underway-heading" class="surface-card overflow-hidden">
      <div class="px-4 py-3 border-b border-neutral-100">
        <h2 id="underway-heading" class="font-semibold text-sm text-neutral-900">Rides Underway</h2>
      </div>
      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Booking ID</th>
            <th class="py-2.5 px-4">Rider</th>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4">Route</th>
            <th class="py-2.5 px-4">Stage</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="ride in activeRides"
            :key="ride.rideId"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openRideRow($event, ride)"
          >
            <td class="py-3 px-4 whitespace-nowrap">
              <BookingIdCell :booking-id="ride.id" />
            </td>
            <td data-label="Rider" class="py-3 px-4 font-medium text-neutral-900">
              {{ ride.rider }}
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <div class="text-neutral-800">{{ ride.driver ?? 'Unassigned' }}</div>
              <div class="text-[11px] font-mono text-neutral-500">
                {{ ride.plateNumber ?? '—' }}
              </div>
            </td>
            <td
              data-wide
              data-label="Route"
              class="py-3 px-4 max-w-[260px]"
              :title="`${ride.pickup} to ${ride.dropoff}`"
            >
              <div class="truncate font-medium text-neutral-800">{{ ride.pickup }}</div>
              <div class="truncate text-neutral-500">→ {{ ride.dropoff }}</div>
            </td>
            <td data-label="Stage" class="py-3 px-4">
              <StatusBadge :label="ride.stage" tone="info" />
              <div class="text-[11px] text-neutral-500 mt-0.5">
                Requested {{ formatTimestamp(ride.requestedAt) }}
              </div>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button type="button" class="row-action press gap-1" @click="selectedTrip = ride">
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
            v-if="activeRides.length === 0"
            :colspan="6"
            :loading="!loaded"
            :title="loaded ? 'No ride is underway right now.' : 'Loading rides…'"
          />
        </tbody>
      </DataTable>
    </section>

    <section aria-labelledby="online-heading" class="surface-card overflow-hidden">
      <div class="px-4 py-3 border-b border-neutral-100">
        <h2 id="online-heading" class="font-semibold text-sm text-neutral-900">Drivers Online</h2>
      </div>
      <ul class="divide-y divide-neutral-100 text-xs" :aria-busy="loading && !loaded">
        <li
          v-for="driver in onlineDrivers"
          :key="driver.id"
          class="px-4 py-3 flex items-center justify-between gap-3"
        >
          <div>
            <div class="font-semibold text-neutral-900">{{ driver.name }}</div>
            <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
              <span v-if="driver.vehicle">{{ driver.vehicle }}</span>
              <span v-if="driver.plate" class="font-mono">{{ driver.plate }}</span>
              <span v-if="!driver.vehicle && !driver.plate" class="tabular-nums">{{
                driver.phone
              }}</span>
            </div>
          </div>
          <StatusBadge v-if="busyDriverIds.has(driver.driverId)" label="On a trip" tone="info" />
          <span v-else class="text-emerald-700 font-medium">Available</span>
        </li>
        <li v-if="onlineDrivers.length === 0" class="px-4 py-6 text-center text-neutral-500">
          {{ loaded ? 'No driver is online right now.' : 'Loading drivers…' }}
        </li>
      </ul>
    </section>

    <TripDetailsModal :trip="selectedTrip" @close="selectedTrip = null" />
  </div>
</template>
