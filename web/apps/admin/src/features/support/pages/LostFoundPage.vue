<script setup lang="ts">
import { computed } from 'vue'
import { useLostItems } from '@/features/support/composables/use-lost-items'
import {
  LOST_ITEM_STATUS_LABELS,
  lostItemStatusTone,
} from '@/features/support/domain/lost-item-records'
import type { LostItemStatus } from '@/features/support/types'
import {
  BaseSelect,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  formatTimestamp,
  useDataTable,
  useUrlQuery,
} from '@/shared'

const VALID_STATUSES: readonly ('all' | LostItemStatus)[] = ['all', 'pending', 'found', 'not_found']

const searchQuery = useUrlQuery('q', '')

const {
  reports,
  hasMore,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
  loaded,
  loading,
  error,
  refresh,
} = useLostItems({ search: searchQuery })

const statusFilter = useUrlQuery<'all' | LostItemStatus>('status', 'all', (raw) =>
  VALID_STATUSES.includes(raw as 'all' | LostItemStatus) ? (raw as 'all' | LostItemStatus) : 'all',
)

const filteredReports = computed(() =>
  statusFilter.value === 'all'
    ? reports.value
    : reports.value.filter((item) => item.status === statusFilter.value),
)

const hasActiveFilters = computed(() => searchQuery.value !== '' || statusFilter.value !== 'all')

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'all'
}

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedReports,
} = useDataTable(filteredReports, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Lost &amp; Found" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="w-full md:max-w-sm">
          <SearchField
            v-model="searchQuery"
            placeholder="Search trip, item, rider or driver..."
            aria-label="Search lost item reports"
          />
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter lost item reports by status"
            :options="[
              { label: 'All Statuses', value: 'all' },
              { label: LOST_ITEM_STATUS_LABELS.pending, value: 'pending' },
              { label: LOST_ITEM_STATUS_LABELS.found, value: 'found' },
              { label: LOST_ITEM_STATUS_LABELS.not_found, value: 'not_found' },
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
            <th class="py-2.5 px-4">Reported &amp; Trip</th>
            <th class="py-2.5 px-4">Item</th>
            <th class="py-2.5 px-4">Rider</th>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4">Driver's Answer</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-xs">
          <tr
            v-for="item in paginatedReports"
            :key="item.id"
            class="align-top hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4 max-w-56">
              <div class="text-neutral-900">{{ formatTimestamp(item.reportedAt) }}</div>
              <div class="text-[11px] text-neutral-500 font-mono">{{ item.tripReference }}</div>
              <div v-if="item.route" class="text-[11px] text-neutral-500">{{ item.route }}</div>
            </td>
            <td data-wide data-label="Item" class="py-3 px-4 max-w-[240px]">
              <div class="text-neutral-900 whitespace-pre-line break-words">
                {{ item.description }}
              </div>
            </td>
            <td data-label="Rider" class="py-3 px-4">
              <div class="font-medium text-neutral-900">{{ item.riderName }}</div>
              <div class="text-[11px] text-neutral-500 tabular-nums">{{ item.riderPhone }}</div>
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <div class="font-medium text-neutral-900">{{ item.driverName }}</div>
              <div class="text-[11px] text-neutral-500 tabular-nums">{{ item.driverPhone }}</div>
            </td>
            <td data-wide data-label="Driver's Answer" class="py-3 px-4 max-w-[260px]">
              <StatusBadge
                v-if="item.status !== 'found'"
                :label="LOST_ITEM_STATUS_LABELS[item.status]"
                :tone="lostItemStatusTone(item.status)"
              />
              <span v-else class="font-medium text-emerald-700">
                {{ LOST_ITEM_STATUS_LABELS.found }}
              </span>
              <div v-if="item.driverNote" class="mt-1 text-neutral-700 break-words">
                {{ item.driverNote }}
              </div>
              <div v-if="item.respondedAt" class="mt-0.5 text-[11px] text-neutral-500">
                {{ formatTimestamp(item.respondedAt) }}
              </div>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedReports.length === 0 && (loaded || !error)"
            :colspan="5"
            :loading="loading && !loaded"
            :title="
              !loaded
                ? 'Loading lost item reports…'
                : hasActiveFilters
                  ? hasMore
                    ? 'No loaded reports match these filters'
                    : 'No reports match these filters'
                  : 'No lost items reported'
            "
            :description="
              !loaded || hasActiveFilters
                ? undefined
                : 'Items riders report leaving in a vehicle appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredReports.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="reports.length"
        noun="reports"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
