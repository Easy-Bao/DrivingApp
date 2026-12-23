<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  BookingIdCell,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatTile,
  TablePagination,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  useDataTable,
} from '@/shared'
import { useWalletLedger } from '@/features/payments'

const searchQuery = ref('')
const {
  entries,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
} = useWalletLedger({ search: searchQuery })

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(entries, {
  initialPageSize: 15,
  resetDeps: [searchQuery],
})

const totalCreditedCentavos = computed(() =>
  entries.value.reduce((sum, entry) => sum + entry.amountCentavos, 0),
)
const totalCommissionCentavos = computed(() =>
  entries.value.reduce((sum, entry) => sum + entry.commissionCentavos, 0),
)

function formatSignedCentavos(centavos: number): string {
  if (centavos > 0) return `+${formatCentavos(centavos)}`
  if (centavos < 0) return `-${formatCentavos(Math.abs(centavos))}`
  return formatCentavos(0)
}

function exportCsv() {
  exportToCsv(
    'easyride-wallet-ledger',
    ['Entry', 'Trip', 'Driver', 'Kind', 'Driver Credit PHP', 'Commission PHP', 'Recorded'],
    entries.value.map((entry) => [
      entry.id,
      entry.tripId,
      `${entry.driverName} (${entry.driverId})`,
      entry.kind,
      (entry.amountCentavos / 100).toFixed(2),
      (entry.commissionCentavos / 100).toFixed(2),
      entry.createdAt,
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Wallet Ledger"
      description="Trip earnings credited to driver wallets and commission kept per trip. For booking credits, see Credit Top-ups."
    >
      <template #actions>
        <RouterLink
          to="/payments/top-ups"
          class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
        >
          Credit Top-ups
        </RouterLink>
      </template>
    </PageHeader>

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid" :aria-busy="loading && !loaded">
      <StatTile
        label="Credited to Drivers"
        :value="loaded ? formatCentavos(totalCreditedCentavos) : '—'"
      />
      <StatTile
        label="Commission Kept"
        :value="loaded ? formatCentavos(totalCommissionCentavos) : '—'"
      />
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="table-toolbar">
        <SearchField
          v-model="searchQuery"
          placeholder="Search entry, trip or driver..."
          aria-label="Search wallet ledger"
          class="md:w-80"
        />
        <button
          type="button"
          :disabled="entries.length === 0"
          class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press self-start md:self-auto"
          @click="exportCsv"
        >
          Export CSV
        </button>
      </div>

      <DataTable fold="compact" :aria-busy="searching || (loading && !loaded)">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Entry &amp; Trip</th>
            <th class="py-3 px-4">Driver</th>
            <th class="py-3 px-4">Kind</th>
            <th class="py-3 px-4 text-end">Driver Credit</th>
            <th class="py-3 px-4 text-end">Commission</th>
            <th class="py-3 px-4">Recorded</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="entry in paginatedItems"
            :key="entry.id"
            class="hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4">
              <div class="font-mono font-bold text-neutral-900">{{ entry.id }}</div>
              <BookingIdCell v-if="entry.tripId" :booking-id="entry.tripId" label="Booking ID" />
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ entry.driverName }}</div>
              <div class="text-[11px] font-mono text-neutral-500">{{ entry.driverId }}</div>
            </td>
            <td data-label="Kind" class="py-3 px-4 text-neutral-700">{{ entry.kind }}</td>
            <td
              data-label="Driver Credit"
              class="py-3 px-4 text-end font-mono font-bold tabular-nums"
              :class="entry.amountCentavos < 0 ? 'text-rose-700' : 'text-neutral-900'"
            >
              {{ formatSignedCentavos(entry.amountCentavos) }}
            </td>
            <td
              data-label="Commission"
              class="py-3 px-4 text-end font-mono tabular-nums text-neutral-700"
            >
              {{ formatCentavos(entry.commissionCentavos) }}
            </td>
            <td data-label="Recorded" class="py-3 px-4 text-neutral-600">
              {{ formatTimestamp(entry.createdAt) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="6"
            :loading="searching || (loading && !loaded)"
            :illustration="searchQuery ? 'search' : 'emptyList'"
            :title="
              searching || (loading && !loaded)
                ? 'Loading wallet entries…'
                : searchQuery
                  ? 'No matching wallet entries'
                  : 'No wallet entries yet'
            "
            :description="
              searching || (loading && !loaded)
                ? undefined
                : searchQuery
                  ? 'Try another search.'
                  : 'Entries appear once a driver confirms cash payment for a trip.'
            "
            :show-reset="Boolean(searchQuery)"
            @reset="searchQuery = ''"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="entries.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="entries.length"
        noun="wallet entries"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
