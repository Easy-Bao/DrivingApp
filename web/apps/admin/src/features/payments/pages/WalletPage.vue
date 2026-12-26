<script setup lang="ts">
import { computed } from 'vue'
import { RouterLink } from 'vue-router'
import {
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  exportToCsv,
  formatCentavos,
  formatTimestamp,
  useDataTable,
  useUrlQuery,
} from '@/shared'
import { useDriverEarnings } from '@/features/payments'

const searchQuery = useUrlQuery('q', '')

const {
  earnings,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
  loaded,
  loading,
  error,
  refresh,
} = useDriverEarnings({ search: searchQuery })

const wallets = computed(() =>
  [...earnings.value].sort((left, right) => right.balanceCentavos - left.balanceCentavos),
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(wallets, {
  initialPageSize: 10,
  resetDeps: [searchQuery],
})

function exportCsv() {
  exportToCsv(
    'easyride-driver-wallets',
    ['Driver ID', 'Driver', 'Phone', 'Plate', 'Balance PHP', 'Last Credit'],
    wallets.value.map((wallet) => [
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
  <div class="space-y-5">
    <PageHeader title="Driver Wallets" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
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
            class="h-8 px-3 inline-flex items-center rounded-lg border border-neutral-200 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 press"
          >
            View Ledger
          </RouterLink>
          <button
            type="button"
            :disabled="wallets.length === 0"
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportCsv"
          >
            Export CSV
          </button>
        </div>
      </div>

      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4">Phone</th>
            <th class="py-2.5 px-4 text-end">Balance</th>
            <th class="py-2.5 px-4">Last Credit</th>
            <th class="py-2.5 px-4">Account</th>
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
              <div
                class="flex flex-wrap items-center gap-x-2 text-[11px] font-mono text-neutral-500"
              >
                <span>{{ wallet.id }}</span>
                <span v-if="wallet.plateNumber">{{ wallet.plateNumber }}</span>
              </div>
            </td>
            <td data-label="Phone" class="py-3 px-4 tabular-nums text-neutral-600">
              {{ wallet.phone }}
            </td>
            <td
              data-label="Balance"
              class="py-3 px-4 text-end font-semibold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(wallet.balanceCentavos) }}
            </td>
            <td data-label="Last Credit" class="py-3 px-4 text-neutral-600">
              {{ formatTimestamp(wallet.balanceUpdatedAt) || 'Never' }}
            </td>
            <td data-label="Account" class="py-3 px-4">
              <StatusBadge v-if="wallet.suspended" label="Suspended" tone="danger" />
              <span v-else class="text-neutral-600">Active</span>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="5"
            :loading="loading && !loaded"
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
                  ? undefined
                  : 'Balances appear once drivers complete confirmed cash trips.'
            "
            :show-reset="Boolean(searchQuery)"
            @reset="searchQuery = ''"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="wallets.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="earnings.length"
        noun="drivers"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
