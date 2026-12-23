<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink } from 'vue-router'
import {
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  StatTile,
  StatusBadge,
  TablePagination,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  useDataTable,
} from '@/shared'
import { useDriverEarnings } from '@/features/payments'

const { earnings, hasMore, loaded, loading, error, refresh } = useDriverEarnings()

const searchQuery = ref('')

const wallets = computed(() =>
  [...earnings.value].sort((left, right) => right.balanceCentavos - left.balanceCentavos),
)

const filteredWallets = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  if (!query) return wallets.value
  return wallets.value.filter(
    (wallet) =>
      wallet.name.toLowerCase().includes(query) ||
      wallet.id.toLowerCase().includes(query) ||
      wallet.phone.toLowerCase().includes(query) ||
      wallet.plateNumber.toLowerCase().includes(query),
  )
})

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredWallets, {
  initialPageSize: 10,
  resetDeps: [searchQuery],
})

const totalBalanceCentavos = computed(() =>
  wallets.value.reduce((sum, wallet) => sum + wallet.balanceCentavos, 0),
)
const fundedWallets = computed(
  () => wallets.value.filter((wallet) => wallet.balanceCentavos > 0).length,
)

function exportCsv() {
  exportToCsv(
    'easyride-driver-wallets',
    ['Driver ID', 'Driver', 'Phone', 'Plate', 'Balance PHP', 'Last Credit'],
    filteredWallets.value.map((wallet) => [
      wallet.id,
      wallet.name,
      wallet.phone,
      wallet.plateNumber,
      (wallet.balanceCentavos / 100).toFixed(2),
      wallet.balanceUpdatedAt,
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Driver Wallets"
      description="What each driver has earned from trips with confirmed cash."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid" :aria-busy="loading && !loaded">
      <StatTile
        label="Total Balance"
        :value="loaded ? formatCentavos(totalBalanceCentavos) : '—'"
      />
      <StatTile
        label="Drivers With a Balance"
        :value="loaded ? `${fundedWallets} / ${wallets.length}` : '—'"
      />
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="table-toolbar">
        <SearchField
          v-model="searchQuery"
          placeholder="Search driver, ID, phone or plate..."
          aria-label="Search driver wallets"
          class="md:w-80"
        />
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/payments/transactions"
            class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 press"
          >
            View Ledger
          </RouterLink>
          <button
            type="button"
            :disabled="filteredWallets.length === 0"
            class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Driver</th>
            <th class="py-3 px-4">Phone</th>
            <th class="py-3 px-4 text-end">Balance</th>
            <th class="py-3 px-4">Last Credit</th>
            <th class="py-3 px-4">Account</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="wallet in paginatedItems"
            :key="wallet.id"
            class="hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ wallet.name }}</div>
              <div class="text-[11px] font-mono text-neutral-500">
                {{ [wallet.id, wallet.plateNumber].filter(Boolean).join(' · ') }}
              </div>
            </td>
            <td data-label="Phone" class="py-3 px-4 font-mono text-neutral-600">
              {{ wallet.phone }}
            </td>
            <td
              data-label="Balance"
              class="py-3 px-4 text-end font-mono font-bold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(wallet.balanceCentavos) }}
            </td>
            <td data-label="Last Credit" class="py-3 px-4 text-neutral-600">
              {{ formatTimestamp(wallet.balanceUpdatedAt) || 'Never' }}
            </td>
            <td data-label="Account" class="py-3 px-4">
              <StatusBadge
                :label="wallet.suspended ? 'Suspended' : 'Active'"
                :tone="wallet.suspended ? 'danger' : 'success'"
              />
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="5"
            :loading="loading && !loaded"
            :illustration="searchQuery ? 'search' : 'emptyList'"
            :title="
              loading && !loaded
                ? 'Loading wallets…'
                : searchQuery
                  ? 'No matching wallets'
                  : 'No driver wallets yet'
            "
            :description="
              loading && !loaded
                ? undefined
                : searchQuery
                  ? 'Try another search.'
                  : 'Driver wallet balances appear here once drivers complete confirmed cash trips.'
            "
            :show-reset="Boolean(searchQuery)"
            @reset="searchQuery = ''"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredWallets.length"
        :items-per-page="itemsPerPage"
      />
      <p v-if="hasMore" class="px-4 pb-3 text-[11px] text-neutral-500">
        Showing the 200 most recently active drivers.
      </p>
    </div>
  </div>
</template>
