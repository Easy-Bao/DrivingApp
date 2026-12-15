<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  EmptyTableRow,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  TablePagination,
  useDataTable,
} from '@/shared'
import { useWalletLedger } from '@/features/payments'

const { entries, hasMore, loaded, loading, error, refresh } = useWalletLedger()

const searchQuery = ref('')

const filteredEntries = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  if (!query) return entries.value
  return entries.value.filter(
    (entry) =>
      entry.id.toLowerCase().includes(query) ||
      entry.tripId.toLowerCase().includes(query) ||
      entry.driverId.toLowerCase().includes(query) ||
      entry.driverName.toLowerCase().includes(query),
  )
})

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredEntries, {
  initialPageSize: 15,
  resetDeps: [searchQuery],
})

const totalCreditedCentavos = computed(() =>
  entries.value.reduce((sum, entry) => sum + entry.amountCentavos, 0),
)
const totalCommissionCentavos = computed(() =>
  entries.value.reduce((sum, entry) => sum + entry.commissionCentavos, 0),
)

function exportCsv() {
  exportToCsv(
    'easyride-wallet-ledger',
    ['Entry', 'Trip', 'Driver', 'Kind', 'Driver Credit PHP', 'Commission PHP', 'Recorded'],
    filteredEntries.value.map((entry) => [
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
      description="Every credit to a driver wallet, with the commission kept on that trip."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Credited to Drivers</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ formatCentavos(totalCreditedCentavos) }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Commission Kept</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ formatCentavos(totalCommissionCentavos) }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
        <SearchField
          v-model="searchQuery"
          placeholder="Search entry, trip or driver..."
          aria-label="Search wallet ledger"
          class="md:w-80"
        />
        <button
          type="button"
          class="px-3 py-1.5 border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 cursor-pointer press self-start md:self-auto"
          @click="exportCsv"
        >
          Export CSV
        </button>
      </div>

      <div class="overflow-x-auto">
        <table class="min-w-[760px] w-full text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Entry &amp; Trip</th>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Kind</th>
              <th class="py-3 px-4 text-right">Driver Credit</th>
              <th class="py-3 px-4 text-right">Commission</th>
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
                <div class="text-[11px] font-mono text-neutral-500">{{ entry.tripId }}</div>
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ entry.driverName }}</div>
                <div class="text-[11px] font-mono text-neutral-500">{{ entry.driverId }}</div>
              </td>
              <td class="py-3 px-4 text-neutral-700">{{ entry.kind }}</td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
                +{{ formatCentavos(entry.amountCentavos) }}
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums text-neutral-700">
                {{ formatCentavos(entry.commissionCentavos) }}
              </td>
              <td class="py-3 px-4 text-neutral-600">{{ formatTimestamp(entry.createdAt) }}</td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="6"
              :title="
                loading && !loaded
                  ? 'Loading wallet entries...'
                  : searchQuery
                    ? 'No matching wallet entries'
                    : 'No wallet entries yet'
              "
              :description="
                loading && !loaded
                  ? ''
                  : searchQuery
                    ? 'Try another search.'
                    : 'Entries appear once a driver confirms cash payment for a trip.'
              "
              :show-reset="Boolean(searchQuery)"
              @reset="searchQuery = ''"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredEntries.length"
        :items-per-page="itemsPerPage"
      />
      <p v-if="hasMore" class="px-4 pb-3 text-[11px] text-neutral-500">
        Showing the newest 200 entries.
      </p>
    </div>
  </div>
</template>
