<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import { useBiddingSessions, type BidSession, type BidSessionStatus } from '@/features/trips'
import {
  BaseSelect,
  BookingIdCell,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  ModalDialog,
  PageHeader,
  RouteTimeline,
  SearchField,
  StatusBadge,
  TablePagination,
  formatCentavos,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useUrlQuery,
} from '@/shared'

const VALID_STATUSES: readonly ('all' | BidSessionStatus)[] = [
  'all',
  'open',
  'accepted',
  'declined',
  'expired',
  'cancelled',
]

const searchQuery = useUrlQuery('q', '')

const {
  sessions,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
  loaded,
  loading,
  error,
  refresh,
  updatedAt,
  bidSessionStatusTone,
} = useBiddingSessions({ search: searchQuery })

const statusFilter = useUrlQuery<'all' | BidSessionStatus>('status', 'all', (raw) =>
  VALID_STATUSES.includes(raw as 'all' | BidSessionStatus)
    ? (raw as 'all' | BidSessionStatus)
    : 'all',
)
const inspectedSession = ref<BidSession | null>(null)

const filteredSessions = computed(() =>
  statusFilter.value === 'all'
    ? sessions.value
    : sessions.value.filter((session) => session.status === statusFilter.value),
)

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedSessions,
} = useDataTable(filteredSessions, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})

const hasActiveFilters = computed(() => searchQuery.value !== '' || statusFilter.value !== 'all')

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'all'
}

function openSessionRow(event: Event, session: BidSession) {
  if (isInteractiveTarget(event)) return
  inspectedSession.value = session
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
  <div class="space-y-5">
    <PageHeader title="Live Bidding" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="w-full sm:w-80">
          <SearchField
            v-model="searchQuery"
            placeholder="Search reference, rider, place..."
            aria-label="Search bidding sessions"
          />
        </div>

        <div class="flex flex-wrap items-center gap-2">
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

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Session / Ref</th>
            <th class="py-2.5 px-4">Rider</th>
            <th class="py-2.5 px-4">Route</th>
            <th class="py-2.5 px-4">Rider Offer</th>
            <th class="py-2.5 px-4">Request</th>
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Actions</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="session in paginatedSessions"
            :key="session.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openSessionRow($event, session)"
          >
            <td class="py-3 px-4 whitespace-nowrap">
              <div class="font-mono font-semibold text-neutral-900">{{ session.id }}</div>
              <BookingIdCell
                v-if="session.bookingRef"
                :booking-id="session.bookingRef"
                label="Booking Reference"
              />
            </td>
            <td data-label="Rider" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ session.passenger }}</div>
              <div class="text-[11px] text-neutral-500 tabular-nums">
                {{ session.passengerPhone }}
              </div>
            </td>
            <td
              data-wide
              data-label="Route"
              class="py-3 px-4 text-neutral-600 max-w-[260px]"
              :title="`${session.pickup} to ${session.dropoff}`"
            >
              <div class="truncate font-medium text-neutral-800">{{ session.pickup }}</div>
              <div class="truncate text-neutral-500">→ {{ session.dropoff }}</div>
            </td>
            <td data-label="Rider Offer" class="py-3 px-4 tabular-nums">
              <div class="font-semibold text-neutral-900">
                {{ formatCentavos(session.passengerOfferCentavos) }}
              </div>
              <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
                <span>{{ session.distanceKm.toFixed(1) }} km</span>
                <span v-if="session.discount">{{ session.discount }} discount</span>
              </div>
            </td>
            <td data-label="Request" class="py-3 px-4">
              <div class="font-medium text-neutral-800">
                {{ session.targetDriver ? `Asked ${session.targetDriver}` : 'All nearby drivers' }}
              </div>
              <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
                <span>
                  {{ session.offers.length }}
                  {{ session.offers.length === 1 ? 'offer' : 'offers' }}
                </span>
                <span>{{ expiryLabel(session) }}</span>
              </div>
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="session.status !== 'accepted'"
                :label="formatStatusLabel(session.status)"
                :tone="bidSessionStatusTone(session.status)"
              />
              <span v-else class="text-neutral-600">Accepted</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button
                type="button"
                class="row-action press gap-1"
                @click="inspectedSession = session"
              >
                <span>View Offers</span>
                <Icon
                  icon="lucide:chevron-right"
                  class="text-xs text-neutral-400"
                  aria-hidden="true"
                />
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedSessions.length === 0"
            :colspan="7"
            :loading="!loaded"
            :title="
              !loaded
                ? 'Loading bidding sessions…'
                : hasActiveFilters
                  ? 'No bidding sessions match the selected filters'
                  : 'No bidding sessions yet'
            "
            :description="
              !loaded || hasActiveFilters ? undefined : 'Live rider fare offers appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredSessions.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="sessions.length"
        noun="sessions"
        @load-more="loadMore()"
      />
    </div>

    <ModalDialog
      :open="Boolean(inspectedSession)"
      :title="inspectedSession ? `Bid Session ${inspectedSession.id}` : ''"
      size="lg"
      close-label="Close offer inspector"
      @update:open="(open) => !open && (inspectedSession = null)"
    >
      <template v-if="inspectedSession" #header-meta>
        <StatusBadge
          v-if="inspectedSession.status !== 'accepted'"
          :label="formatStatusLabel(inspectedSession.status)"
          :tone="bidSessionStatusTone(inspectedSession.status)"
        />
      </template>

      <template v-if="inspectedSession" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-mono text-neutral-700">{{ inspectedSession.bookingRef }}</span>
          <span>{{ formatTimestamp(inspectedSession.createdAt) }}</span>
        </div>
      </template>

      <div v-if="inspectedSession" class="space-y-4 text-xs">
        <div class="p-3.5 bg-neutral-50 rounded-lg">
          <RouteTimeline :pickup="inspectedSession.pickup" :dropoff="inspectedSession.dropoff" />
        </div>

        <div class="grid grid-cols-1 sm:grid-cols-2 gap-3 bg-neutral-50 p-3 rounded-lg">
          <div>
            <div class="text-neutral-500">Rider Offer</div>
            <div class="font-semibold tabular-nums text-neutral-900">
              {{ formatCentavos(inspectedSession.passengerOfferCentavos) }}
            </div>
          </div>
          <div>
            <div class="text-neutral-500">Rider</div>
            <div class="font-semibold text-neutral-900">{{ inspectedSession.passenger }}</div>
            <div class="text-neutral-500 tabular-nums">{{ inspectedSession.passengerPhone }}</div>
          </div>
          <div v-if="inspectedSession.note" class="sm:col-span-2">
            <div class="text-neutral-500">Pickup Note</div>
            <div class="text-neutral-800">{{ inspectedSession.note }}</div>
          </div>
        </div>

        <div class="space-y-2">
          <h3 class="text-xs font-semibold text-neutral-900">
            Driver Responses ({{ inspectedSession.offers.length }})
          </h3>
          <div
            v-if="inspectedSession.offers.length === 0"
            class="p-4 text-center text-xs text-neutral-500 bg-neutral-50 rounded-lg"
          >
            No driver has sent an offer.
          </div>
          <ul v-else class="divide-y divide-neutral-100 rounded-lg bg-neutral-50/70">
            <li
              v-for="offer in inspectedSession.offers"
              :key="offer.id"
              class="flex flex-col sm:flex-row sm:items-center justify-between gap-2 px-3 py-2.5 text-xs"
            >
              <div>
                <div
                  class="flex flex-wrap items-center gap-x-2 font-semibold text-neutral-900 tabular-nums"
                >
                  <span>{{ offer.driverName }}</span>
                  <span>{{ formatCentavos(offer.fareCentavos) }}</span>
                </div>
                <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
                  <span v-if="offer.vehicleType">{{ offer.vehicleType }}</span>
                  <span v-if="offer.plate" class="font-mono">{{ offer.plate }}</span>
                  <span v-if="!offer.vehicleType && !offer.plate">No vehicle</span>
                  <span>{{ formatTimestamp(offer.createdAt) }}</span>
                </div>
              </div>
              <StatusBadge
                v-if="offer.status !== 'accepted'"
                :label="formatStatusLabel(offer.status)"
                :tone="offerTone(offer.status)"
              />
              <span v-else class="font-medium text-emerald-700">Accepted</span>
            </li>
          </ul>
        </div>
      </div>

      <template #footer>
        <button
          type="button"
          class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
          @click="inspectedSession = null"
        >
          Close
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
