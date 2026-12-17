<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink } from 'vue-router'
import {
  DEFAULT_REPORT_RANGE,
  DOCUMENT_TYPE_LABELS,
  ReportFilterBar,
  formatReportMonth,
  humanizeKey,
  useReport,
  type DocumentExpiryRow,
  type ReportRange,
} from '@/features/reports'
import { EmptyTableRow, LoadErrorBanner, PageHeader, StatusBadge, exportToCsv } from '@/shared'

const range = ref<ReportRange>(DEFAULT_REPORT_RANGE)
const { rows, loaded, loading, error, refresh } = useReport<DocumentExpiryRow>(
  'document-expiry',
  range,
)

const currentMonth = (() => {
  const now = new Date()
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-01`
})()

const documentTypes = computed(() =>
  [...new Set(rows.value.map((row) => row.document_type))].sort(),
)

const months = computed(() => {
  const grouped = new Map<string, Record<string, number>>()
  for (const row of rows.value) {
    const counts = grouped.get(row.month) ?? {}
    counts[row.document_type] = (counts[row.document_type] ?? 0) + row.documents
    grouped.set(row.month, counts)
  }
  return [...grouped.entries()]
    .sort(([left], [right]) => left.localeCompare(right))
    .map(([month, counts]) => ({
      month,
      counts,
      total: Object.values(counts).reduce((sum, value) => sum + value, 0),
      past: month < currentMonth,
    }))
})

const expiredTotal = computed(() =>
  months.value.filter((item) => item.past).reduce((sum, item) => sum + item.total, 0),
)
const upcomingTotal = computed(() =>
  months.value.filter((item) => !item.past).reduce((sum, item) => sum + item.total, 0),
)

function typeLabel(value: string): string {
  return DOCUMENT_TYPE_LABELS[value] ?? humanizeKey(value)
}

function exportRows() {
  exportToCsv(
    'easyride-document-expiry',
    ['Month', ...documentTypes.value.map(typeLabel), 'Total'],
    months.value.map((item) => [
      item.month,
      ...documentTypes.value.map((type) => item.counts[type] ?? 0),
      item.total,
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Document Expiry"
      description="Approved driver documents by the month they expire, for the next six months."
    />

    <ReportFilterBar :show-range="false" :can-export="rows.length > 0" @export="exportRows">
      <RouterLink
        to="/documents/expiring"
        class="text-xs font-semibold text-neutral-700 underline underline-offset-2 hover:text-neutral-900"
      >
        Review expiring documents
      </RouterLink>
    </ReportFilterBar>
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4" :aria-busy="loading && !loaded">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Already Expired</span>
        <div
          class="text-xl font-bold font-mono tabular-nums mt-1"
          :class="loaded && expiredTotal > 0 ? 'text-rose-700' : 'text-neutral-900'"
        >
          {{ loaded ? expiredTotal : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Expiring This Month or Later</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? upcomingTotal : '—' }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="overflow-x-auto">
        <table class="min-w-[720px] w-full text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Month</th>
              <th v-for="type in documentTypes" :key="type" class="py-3 px-4 text-right">
                {{ typeLabel(type) }}
              </th>
              <th class="py-3 px-4 text-right">Total</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="item in months"
              :key="item.month"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4">
                <div class="flex items-center gap-2">
                  <span class="font-semibold text-neutral-900">{{
                    formatReportMonth(item.month)
                  }}</span>
                  <StatusBadge v-if="item.past" label="Expired" tone="danger" />
                </div>
              </td>
              <td
                v-for="type in documentTypes"
                :key="type"
                class="py-3 px-4 text-right font-mono tabular-nums"
              >
                {{ item.counts[type] ?? 0 }}
              </td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
                {{ item.total }}
              </td>
            </tr>
            <EmptyTableRow
              v-if="months.length === 0"
              :colspan="documentTypes.length + 2"
              :loading="loading && !loaded"
              icon="lucide:calendar-clock"
              :title="loading && !loaded ? 'Loading report…' : 'No documents expiring soon'"
              :description="
                loading && !loaded
                  ? undefined
                  : 'No approved document expires in the next six months.'
              "
            />
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>
