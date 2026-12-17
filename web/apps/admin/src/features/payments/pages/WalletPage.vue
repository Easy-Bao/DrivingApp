<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink } from 'vue-router'
import {
  EmptyTableRow,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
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

    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4" :aria-busy="loading && !loaded">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Total Balance</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totalBalanceCentavos) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Drivers With a Balance</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? `${fundedWallets} / ${wallets.length}` : '—' }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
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

      <div class="overflow-x-auto">
        <table class="min-w-[720px] w-full text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Phone</th>
              <th class="py-3 px-4 text-right">Balance</th>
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
              <td class="py-3 px-4 font-mono text-neutral-600">{{ wallet.phone }}</td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
                {{ formatCentavos(wallet.balanceCentavos) }}
              </td>
              <td class="py-3 px-4 text-neutral-600">
                {{ formatTimestamp(wallet.balanceUpdatedAt) || 'Never' }}
              </td>
              <td class="py-3 px-4">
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
              :icon="searchQuery ? 'lucide:search-x' : 'lucide:wallet'"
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
        </table>
      </div>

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
