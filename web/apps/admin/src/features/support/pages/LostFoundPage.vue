<script setup lang="ts">
import { computed, ref } from 'vue'
import { useLostItems } from '@/features/support/composables/use-lost-items'
import {
  LOST_ITEM_STATUS_LABELS,
  lostItemStatusTone,
} from '@/features/support/domain/lost-item-records'
import type { LostItemStatus } from '@/features/support/types'
import {
  BaseSelect,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  formatTimestamp,
  useDataTable,
} from '@/shared'

const { reports, waitingCount, hasMore, loaded, loading, error, refresh } = useLostItems()

const searchQuery = ref('')
const statusFilter = ref<'all' | LostItemStatus>('all')

const filteredReports = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return reports.value.filter((item) => {
    const matchesStatus = statusFilter.value === 'all' || item.status === statusFilter.value
    const matchesSearch =
      !query ||
      [
        item.tripReference,
        item.description,
        item.riderName,
        item.riderPhone,
        item.driverName,
        item.driverPhone,
      ].some((field) => field.toLowerCase().includes(query))
    return matchesStatus && matchesSearch
  })
})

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
  <div class="space-y-6">
    <PageHeader
      title="Lost &amp; Found"
      description="Items riders reported leaving in a vehicle, and what the driver answered. Reports still waiting on the driver come first."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-200 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
        <div class="w-full md:max-w-sm">
          <SearchField
            v-model="searchQuery"
            placeholder="Search trip, item, rider or driver..."
            aria-label="Search lost item reports"
          />
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <span
            v-if="waitingCount > 0"
            class="px-2.5 py-1 rounded-lg bg-amber-50 border border-amber-200 text-[11px] font-semibold text-amber-800 tabular-nums"
          >
            {{ hasMore ? 'Waiting on driver in loaded reports:' : 'Waiting on driver:' }}
            {{ waitingCount }}
          </span>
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

      <div class="overflow-x-auto">
        <table
          class="min-w-[820px] w-full text-left border-collapse"
          :aria-busy="loading && !loaded"
        >
          <thead>
            <tr
              class="border-b border-neutral-200 bg-neutral-50/70 text-[11px] font-semibold uppercase tracking-wider text-neutral-500"
            >
              <th class="py-3 px-4">Reported &amp; Trip</th>
              <th class="py-3 px-4">Item</th>
              <th class="py-3 px-4">Rider</th>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Driver's Answer</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-xs">
            <tr
              v-for="item in paginatedReports"
              :key="item.id"
              class="align-top hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3.5 px-4 whitespace-nowrap">
                <div class="text-neutral-900">{{ formatTimestamp(item.reportedAt) }}</div>
                <div class="text-[11px] text-neutral-500 font-mono">{{ item.tripReference }}</div>
                <div v-if="item.route" class="text-[11px] text-neutral-500">{{ item.route }}</div>
              </td>
              <td class="py-3.5 px-4 max-w-[240px]">
                <div class="text-neutral-900 whitespace-pre-line break-words">
                  {{ item.description }}
                </div>
              </td>
              <td class="py-3.5 px-4">
                <div class="font-medium text-neutral-900">{{ item.riderName }}</div>
                <div class="text-[11px] text-neutral-500 font-mono">{{ item.riderPhone }}</div>
              </td>
              <td class="py-3.5 px-4">
                <div class="font-medium text-neutral-900">{{ item.driverName }}</div>
                <div class="text-[11px] text-neutral-500 font-mono">{{ item.driverPhone }}</div>
              </td>
              <td class="py-3.5 px-4 max-w-[260px]">
                <StatusBadge
                  :label="LOST_ITEM_STATUS_LABELS[item.status]"
                  :tone="lostItemStatusTone(item.status)"
                />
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
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:package-search'"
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
                !loaded
                  ? undefined
                  : hasActiveFilters
                    ? 'Try adjusting your search or status filter.'
                    : 'When a rider reports leaving something in a vehicle, it appears here.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredReports.length"
        :items-per-page="itemsPerPage"
      />
      <p v-if="hasMore" class="px-4 pb-3 text-[11px] text-neutral-500">
        Search, filters, and counts cover the first {{ reports.length }} reports, waiting ones
        first.
      </p>
    </div>
  </div>
</template>
