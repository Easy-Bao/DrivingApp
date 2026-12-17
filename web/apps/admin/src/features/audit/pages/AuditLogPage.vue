<script setup lang="ts">
import { ref } from 'vue'
import {
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  SegmentedToggle,
  StatusBadge,
  TablePagination,
  exportToCsv,
  formatTimestamp,
  useDataTable,
} from '@/shared'
import { useAuditLog, type AuditView } from '@/features/audit'

const VIEW_OPTIONS: { label: string; value: AuditView }[] = [
  { label: 'Admins', value: 'admins' },
  { label: 'Everyone', value: 'all' },
]

const view = ref<AuditView>('admins')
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
} = useAuditLog(view, { search: searchQuery })

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(entries, {
  initialPageSize: 15,
  resetDeps: [searchQuery, view],
})

function exportEntries() {
  exportToCsv(
    'audit-log.csv',
    ['Event', 'Time', 'Who', 'Role', 'Action', 'Record'],
    entries.value.map((entry) => [
      entry.id,
      entry.createdAt,
      entry.actorName,
      entry.actorRoleLabel,
      entry.actionLabel,
      entry.target,
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Audit Logs"
      description="Changes made in this console, newest first. Everyone also shows trip events from drivers and riders."
    >
      <template #actions>
        <SegmentedToggle
          v-model="view"
          aria-label="Choose whose actions to show"
          :options="VIEW_OPTIONS"
        />
      </template>
    </PageHeader>

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col md:flex-row md:items-center md:justify-between gap-3"
      >
        <div class="w-full sm:w-64">
          <SearchField
            v-model="searchQuery"
            placeholder="Search who, action, record..."
            aria-label="Search the audit log"
          />
        </div>
        <div class="flex items-center gap-2 self-start md:self-auto">
          <span class="text-xs text-neutral-500 tabular-nums">
            {{ entries.length }}{{ canLoadMore ? '+' : '' }} entries
          </span>
          <button
            type="button"
            class="px-3 py-1.5 bg-white border border-neutral-300 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
            :disabled="entries.length === 0"
            @click="exportEntries"
          >
            Export CSV
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="w-full min-w-[720px] text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">Time</th>
              <th class="py-3 px-4">Who</th>
              <th class="py-3 px-4">Action</th>
              <th class="py-3 px-4">Record</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr v-for="entry in paginatedItems" :key="entry.id" class="hover:bg-neutral-50/50">
              <td class="py-3 px-4 whitespace-nowrap">{{ formatTimestamp(entry.createdAt) }}</td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ entry.actorName }}</div>
                <div class="text-[11px] text-neutral-500">{{ entry.actorRoleLabel }}</div>
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  v-if="entry.tone === 'warning'"
                  :label="entry.actionLabel"
                  tone="warning"
                />
                <span v-else class="text-neutral-800">{{ entry.actionLabel }}</span>
              </td>
              <td class="py-3 px-4 font-mono max-w-xs break-all">{{ entry.target }}</td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="4"
              :loading="searching || (loading && !loaded)"
              :icon="searchQuery.trim() ? 'lucide:search-x' : 'lucide:history'"
              :title="
                loaded && !searching
                  ? searchQuery.trim()
                    ? 'No matching entries'
                    : 'No changes recorded yet'
                  : 'Loading audit log…'
              "
              :description="
                loaded && !searching
                  ? searchQuery.trim()
                    ? 'Try adjusting your search query.'
                    : 'Admin changes and console activity will appear here automatically.'
                  : undefined
              "
              :show-reset="Boolean(searchQuery.trim())"
              @reset="searchQuery = ''"
            />
          </tbody>
        </table>
      </div>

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
        noun="entries"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
