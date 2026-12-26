<script setup lang="ts">
import {
  DataTable,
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
  useUrlQuery,
} from '@/shared'
import { useAuditLog, type AuditView } from '@/features/audit'

const VIEW_OPTIONS: { label: string; value: AuditView }[] = [
  { label: 'Admins', value: 'admins' },
  { label: 'Everyone', value: 'all' },
]

const view = useUrlQuery<AuditView>('view', 'admins', (raw) => (raw === 'all' ? 'all' : 'admins'))
const searchQuery = useUrlQuery('q', '')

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
  <div class="space-y-5">
    <PageHeader title="Audit Logs">
      <template #actions>
        <SegmentedToggle
          v-model="view"
          aria-label="Choose whose actions to show"
          :options="VIEW_OPTIONS"
        />
      </template>
    </PageHeader>

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="w-full sm:w-64">
          <SearchField
            v-model="searchQuery"
            placeholder="Search who, action, record..."
            aria-label="Search the audit log"
          />
        </div>
        <button
          type="button"
          class="h-8 px-3 bg-white border border-neutral-200 text-xs font-medium text-neutral-700 hover:bg-neutral-50 hover:text-neutral-900 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed self-start md:self-auto"
          :disabled="entries.length === 0"
          @click="exportEntries"
        >
          Export CSV
        </button>
      </div>

      <DataTable fold="compact" :aria-busy="searching || (loading && !loaded)">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Time</th>
            <th class="py-2.5 px-4">Who</th>
            <th class="py-2.5 px-4">Action</th>
            <th class="py-2.5 px-4">Record</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr v-for="entry in paginatedItems" :key="entry.id" class="hover:bg-neutral-50/50">
            <td class="py-3 px-4 whitespace-nowrap">{{ formatTimestamp(entry.createdAt) }}</td>
            <td data-label="Who" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ entry.actorName }}</div>
              <div class="text-[11px] text-neutral-500">{{ entry.actorRoleLabel }}</div>
            </td>
            <td data-wide data-label="Action" class="py-3 px-4">
              <StatusBadge
                v-if="entry.tone === 'warning'"
                :label="entry.actionLabel"
                tone="warning"
              />
              <span v-else class="text-neutral-800">{{ entry.actionLabel }}</span>
            </td>
            <td data-label="Record" class="py-3 px-4 font-mono max-w-xs break-all">
              {{ entry.target }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="4"
            :loading="searching || (loading && !loaded)"
            :title="
              loaded && !searching
                ? searchQuery.trim()
                  ? 'No matching entries'
                  : 'No changes recorded yet'
                : 'Loading audit log…'
            "
            :description="
              loaded && !searching && !searchQuery.trim()
                ? 'Console changes appear here as actions are taken.'
                : undefined
            "
            :show-reset="Boolean(searchQuery.trim())"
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
        noun="entries"
        @load-more="loadMore()"
      />
    </div>
  </div>
</template>
