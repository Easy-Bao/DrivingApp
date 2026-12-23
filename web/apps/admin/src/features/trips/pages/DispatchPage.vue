<script setup lang="ts">
import { computed, ref } from 'vue'
import { TripDetailsModal, useLiveDispatch, type TripRecord } from '@/features/trips'
import {
  BookingIdCell,
  DataTable,
  LoadErrorBanner,
  PageHeader,
  StatTile,
  StatusBadge,
  formatCentavos,
  formatTimestamp,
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
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Dispatch"
      description="Requests waiting for a driver, rides underway and drivers online. Refreshes every 15 seconds."
    >
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/trips/bidding"
            class="h-8 px-3 inline-flex items-center rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-xs font-semibold text-neutral-700 transition-colors press"
          >
            Live Bidding
          </RouterLink>
          <RouterLink
            to="/trips/all"
            class="h-8 px-3 inline-flex items-center rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-xs font-semibold text-neutral-700 transition-colors press"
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
      <StatTile label="Drivers online" :value="loaded ? onlineDrivers.length : '—'"
        ><template v-if="loaded" #default>
          {{ availableDriverCount }} free · {{ onlineDrivers.length - availableDriverCount }} on a
          trip
        </template></StatTile
      >
    </div>

    <section
      aria-labelledby="waiting-heading"
      class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card"
    >
      <div class="p-4 border-b border-neutral-100">
        <h2 id="waiting-heading" class="font-bold text-sm text-neutral-900">
          Waiting for a Driver
        </h2>
      </div>
      <DataTable :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Reference</th>
            <th class="py-3 px-4">Rider</th>
            <th class="py-3 px-4">Route</th>
            <th class="py-3 px-4">Offer</th>
            <th class="py-3 px-4">Driver Offers</th>
            <th class="py-3 px-4">Closes In</th>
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
              <div class="text-[11px] font-mono text-neutral-500">
                {{ request.passengerPhone }}
              </div>
            </td>
            <td
              data-wide
              data-label="Route"
              class="py-3 px-4 max-w-[260px]"
              :title="`${request.pickup} → ${request.dropoff}`"
            >
              <div class="truncate font-medium text-neutral-800">{{ request.pickup }}</div>
              <div class="truncate text-neutral-500">→ {{ request.dropoff }}</div>
            </td>
            <td
              data-label="Offer"
              class="py-3 px-4 font-mono font-bold text-neutral-900 tabular-nums"
            >
              {{ formatCentavos(request.passengerOfferCentavos) }}
            </td>
            <td data-label="Driver Offers" class="py-3 px-4 tabular-nums">
              {{ request.offers.length }}
              <span v-if="request.targetDriver" class="text-neutral-500">
                · asked {{ request.targetDriver }}
              </span>
            </td>
            <td data-label="Closes In" class="py-3 px-4 font-semibold tabular-nums">
              {{ closesIn(request.expiresAt) }}
            </td>
          </tr>
          <tr v-if="waitingRequests.length === 0">
            <td colspan="6" class="py-6 px-4 text-center text-neutral-500">
              {{ loaded ? 'No rider is waiting right now.' : 'Loading requests…' }}
            </td>
          </tr>
        </tbody>
      </DataTable>
    </section>

    <section
      aria-labelledby="underway-heading"
      class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card"
    >
      <div class="p-4 border-b border-neutral-100">
        <h2 id="underway-heading" class="font-bold text-sm text-neutral-900">Rides Underway</h2>
      </div>
      <DataTable :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Booking ID</th>
            <th class="py-3 px-4">Rider</th>
            <th class="py-3 px-4">Driver</th>
            <th class="py-3 px-4">Route</th>
            <th class="py-3 px-4">Stage</th>
            <th class="py-3 px-4 text-end">Action</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="ride in activeRides"
            :key="ride.rideId"
            class="hover:bg-neutral-50/60 transition-colors"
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
              :title="`${ride.pickup} → ${ride.dropoff}`"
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
              <button type="button" class="row-action press" @click="selectedTrip = ride">
                View Details
              </button>
            </td>
          </tr>
          <tr v-if="activeRides.length === 0">
            <td colspan="6" class="py-6 px-4 text-center text-neutral-500">
              {{ loaded ? 'No ride is underway right now.' : 'Loading rides…' }}
            </td>
          </tr>
        </tbody>
      </DataTable>
    </section>

    <section
      aria-labelledby="online-heading"
      class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card"
    >
      <div class="p-4 border-b border-neutral-100">
        <h2 id="online-heading" class="font-bold text-sm text-neutral-900">Drivers Online</h2>
      </div>
      <ul class="divide-y divide-neutral-100 text-xs" :aria-busy="loading && !loaded">
        <li
          v-for="driver in onlineDrivers"
          :key="driver.id"
          class="px-4 py-3 flex items-center justify-between gap-3"
        >
          <div>
            <div class="font-semibold text-neutral-900">{{ driver.name }}</div>
            <div class="text-[11px] font-mono text-neutral-500">
              {{ [driver.vehicle, driver.plate].filter(Boolean).join(' · ') || driver.phone }}
            </div>
          </div>
          <StatusBadge
            :label="busyDriverIds.has(driver.driverId) ? 'On a trip' : 'Available'"
            :tone="busyDriverIds.has(driver.driverId) ? 'info' : 'success'"
          />
        </li>
        <li v-if="onlineDrivers.length === 0" class="px-4 py-6 text-center text-neutral-500">
          {{ loaded ? 'No driver is online right now.' : 'Loading drivers…' }}
        </li>
      </ul>
    </section>

    <TripDetailsModal :trip="selectedTrip" @close="selectedTrip = null" />
  </div>
</template>
