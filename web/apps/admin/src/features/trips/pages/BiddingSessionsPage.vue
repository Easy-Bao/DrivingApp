<script setup lang="ts">
import { computed, ref } from 'vue'
import { useBiddingSessions, type BidSession, type BidSessionStatus } from '@/features/trips'
import {
  BaseSelect,
  BookingIdCell,
  EmptyTableRow,
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  RouteTimeline,
  SearchField,
  StatusBadge,
  TablePagination,
  formatCentavos,
  formatTimestamp,
  useDataTable,
} from '@/shared'

const {
  sessions,
  hasMore,
  loaded,
  loading,
  error,
  refresh,
  updatedAt,
  openSessionCount,
  acceptanceRateLabel,
  bidSessionStatusTone,
} = useBiddingSessions()

const searchQuery = ref('')
const statusFilter = ref<'all' | BidSessionStatus>('all')
const inspectedSession = ref<BidSession | null>(null)

const filteredSessions = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return sessions.value.filter((session) => {
    const matchesStatus = statusFilter.value === 'all' || session.status === statusFilter.value
    const matchesQuery =
      !query ||
      session.id.toLowerCase().includes(query) ||
      session.bookingRef.toLowerCase().includes(query) ||
      session.passenger.toLowerCase().includes(query) ||
      session.pickup.toLowerCase().includes(query) ||
      session.dropoff.toLowerCase().includes(query)
    return matchesStatus && matchesQuery
  })
})

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedSessions,
} = useDataTable(filteredSessions, {
  initialPageSize: 5,
  resetDeps: [searchQuery, statusFilter],
})

const hasActiveFilters = computed(() => searchQuery.value !== '' || statusFilter.value !== 'all')

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'all'
}

function expiryLabel(session: BidSession): string {
  if (session.status !== 'open') return `Created ${formatTimestamp(session.createdAt)}`
  const now = updatedAt.value?.getTime() ?? Date.now()
  const seconds = Math.max(0, Math.round((Date.parse(session.expiresAt) - now) / 1000))
  return seconds >= 60 ? `Closes in ${Math.ceil(seconds / 60)} min` : `Closes in ${seconds}s`
}

function offerTone(status: string) {
  if (status === 'accepted') return 'success'
  if (status === 'rejected') return 'neutral'
  return 'info'
}

function formatStatusLabel(status: string): string {
  if (!status) return 'Unknown'
  return status.charAt(0).toUpperCase() + status.slice(1)
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Live Bidding"
      description="Rider fare offers and the counter-offers drivers send back. Refreshes every 15 seconds."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
      >
        <div class="w-full sm:w-80">
          <SearchField
            v-model="searchQuery"
            placeholder="Search reference, rider, place..."
            aria-label="Search bidding sessions"
          />
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <span
            class="px-2.5 py-1 bg-neutral-50 border border-neutral-300 text-[11px] font-semibold text-neutral-800 tabular-nums rounded-lg"
          >
            Open: {{ loaded ? openSessionCount : '—' }}
          </span>
          <span
            class="px-2.5 py-1 bg-neutral-50 border border-neutral-300 text-[11px] font-semibold text-neutral-800 tabular-nums rounded-lg"
          >
            Matched: {{ loaded ? acceptanceRateLabel : '—' }}
          </span>
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter by session status"
            :options="[
              { label: 'All Session States', value: 'all' },
              { label: 'Open', value: 'open' },
              { label: 'Accepted', value: 'accepted' },
              { label: 'Declined', value: 'declined' },
              { label: 'Expired', value: 'expired' },
              { label: 'Cancelled', value: 'cancelled' },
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
        </div>
      </div>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[840px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Session / Ref</th>
              <th class="py-3 px-4">Rider</th>
              <th class="py-3 px-4">Route</th>
              <th class="py-3 px-4">Rider Offer</th>
              <th class="py-3 px-4">Request</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Actions</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="session in paginatedSessions"
              :key="session.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4 whitespace-nowrap">
                <div class="font-mono font-bold text-neutral-900">{{ session.id }}</div>
                <BookingIdCell
                  v-if="session.bookingRef"
                  :booking-id="session.bookingRef"
                  label="Booking Reference"
                />
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ session.passenger }}</div>
                <div class="text-[11px] text-neutral-500 font-mono">
                  {{ session.passengerPhone }}
                </div>
              </td>
              <td
                class="py-3 px-4 text-neutral-600 max-w-[260px]"
                :title="`${session.pickup} → ${session.dropoff}`"
              >
                <div class="truncate font-medium text-neutral-800">{{ session.pickup }}</div>
                <div class="truncate text-neutral-500">→ {{ session.dropoff }}</div>
              </td>
              <td class="py-3 px-4 tabular-nums">
                <div class="font-bold text-neutral-900">
                  {{ formatCentavos(session.passengerOfferCentavos) }}
                </div>
                <div class="text-[11px] text-neutral-500">
                  {{ session.distanceKm.toFixed(1) }} km
                  <span v-if="session.discount"> · {{ session.discount }} discount</span>
                </div>
              </td>
              <td class="py-3 px-4">
                <div class="font-medium text-neutral-800">
                  {{
                    session.targetDriver ? `Asked ${session.targetDriver}` : 'All nearby drivers'
                  }}
                </div>
                <div class="text-[11px] text-neutral-500">
                  {{ session.offers.length }}
                  {{ session.offers.length === 1 ? 'offer' : 'offers' }} ·
                  {{ expiryLabel(session) }}
                </div>
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="formatStatusLabel(session.status)"
                  :tone="bidSessionStatusTone(session.status)"
                />
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  type="button"
                  class="text-xs font-semibold text-neutral-900 hover:underline cursor-pointer"
                  @click="inspectedSession = session"
                >
                  View Offers
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedSessions.length === 0"
              :colspan="7"
              :loading="!loaded"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:gavel'"
              :title="
                !loaded
                  ? 'Loading bidding sessions…'
                  : hasActiveFilters
                    ? 'No bidding sessions match the selected filters'
                    : 'No bidding sessions yet'
              "
              :description="
                !loaded
                  ? undefined
                  : hasActiveFilters
                    ? 'Try adjusting your search query or session status filter.'
                    : 'Live rider fare offers will appear here automatically.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredSessions.length"
        :items-per-page="itemsPerPage"
      />
      <p v-if="hasMore" class="px-4 pb-3 text-[11px] text-neutral-500">
        Showing the newest 200 sessions.
      </p>
    </div>

    <ModalDialog
      :open="Boolean(inspectedSession)"
      :title="inspectedSession ? `Bid Session ${inspectedSession.id}` : ''"
      :subtitle="
        inspectedSession
          ? `Ref: ${inspectedSession.bookingRef} · ${formatTimestamp(inspectedSession.createdAt)}`
          : undefined
      "
      size="lg"
      close-label="Close offer inspector"
      @update:open="(open) => !open && (inspectedSession = null)"
    >
      <template v-if="inspectedSession" #header-meta>
        <StatusBadge
          :label="formatStatusLabel(inspectedSession.status)"
          :tone="bidSessionStatusTone(inspectedSession.status)"
        />
      </template>

      <div v-if="inspectedSession" class="space-y-4 text-xs">
        <div class="p-3.5 bg-neutral-50 border border-neutral-200 rounded-lg">
          <RouteTimeline :pickup="inspectedSession.pickup" :dropoff="inspectedSession.dropoff" />
        </div>

        <div
          class="grid grid-cols-1 sm:grid-cols-2 gap-3 bg-neutral-50 p-3 border border-neutral-200 rounded-lg"
        >
          <div>
            <div class="text-neutral-500">Rider Offer</div>
            <div class="font-bold font-mono tabular-nums text-neutral-900">
              {{ formatCentavos(inspectedSession.passengerOfferCentavos) }}
            </div>
          </div>
          <div>
            <div class="text-neutral-500">Rider</div>
            <div class="font-semibold text-neutral-900">{{ inspectedSession.passenger }}</div>
            <div class="font-mono text-neutral-500">{{ inspectedSession.passengerPhone }}</div>
          </div>
          <div v-if="inspectedSession.note" class="sm:col-span-2">
            <div class="text-neutral-500">Pickup Note</div>
            <div class="text-neutral-800">{{ inspectedSession.note }}</div>
          </div>
        </div>

        <div class="space-y-2">
          <h3 class="text-xs font-bold uppercase tracking-wider text-neutral-500">
            Driver Responses ({{ inspectedSession.offers.length }})
          </h3>
          <div
            v-if="inspectedSession.offers.length === 0"
            class="p-4 text-center text-xs text-neutral-500 border border-dashed border-neutral-200 rounded-lg"
          >
            No driver has sent an offer.
          </div>
          <div
            v-for="offer in inspectedSession.offers"
            :key="offer.id"
            class="flex flex-col sm:flex-row sm:items-center justify-between gap-2 p-3 border border-neutral-200 text-xs rounded-lg"
          >
            <div>
              <div class="font-bold text-neutral-900 tabular-nums">
                {{ offer.driverName }} · {{ formatCentavos(offer.fareCentavos) }}
              </div>
              <div class="text-[11px] font-mono text-neutral-500">
                {{ [offer.vehicleType, offer.plate].filter(Boolean).join(' · ') || 'No vehicle' }}
                · {{ formatTimestamp(offer.createdAt) }}
              </div>
            </div>
            <StatusBadge :label="formatStatusLabel(offer.status)" :tone="offerTone(offer.status)" />
          </div>
        </div>
      </div>

      <template #footer>
        <button
          type="button"
          class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
          @click="inspectedSession = null"
        >
          Close
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
