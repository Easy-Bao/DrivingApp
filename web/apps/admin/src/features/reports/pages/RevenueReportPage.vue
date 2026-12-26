<script setup lang="ts">
import { computed } from 'vue'
import {
  DEFAULT_REPORT_RANGE,
  REPORT_RANGE_LABELS,
  ReportFilterBar,
  formatReportDay,
  useReport,
  type ReportRange,
  type RevenueDayRow,
} from '@/features/reports'
import {
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  StatTile,
  exportToCsv,
  formatCentavos,
  useUrlQuery,
} from '@/shared'

const range = useUrlQuery<ReportRange>('range', DEFAULT_REPORT_RANGE, (raw) =>
  raw in REPORT_RANGE_LABELS ? (raw as ReportRange) : DEFAULT_REPORT_RANGE,
)
const { rows, loaded, loading, error, refresh } = useReport<RevenueDayRow>('revenue', range)

const totals = computed(() =>
  rows.value.reduce(
    (sum, row) => ({
      topUps: sum.topUps + row.top_ups,
      credits: sum.credits + row.credits,
      paid: sum.paid + row.paid_amount,
      commission: sum.commission + row.commission_amount,
    }),
    { topUps: 0, credits: 0, paid: 0, commission: 0 },
  ),
)

function exportRows() {
  exportToCsv(
    `easyride-revenue-${range.value}`,
    ['Day', 'Top-ups', 'Credits Sold', 'Paid PHP', 'Commission PHP'],
    rows.value.map((row) => [
      row.day,
      row.top_ups,
      row.credits,
      (row.paid_amount / 100).toFixed(2),
      (row.commission_amount / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Revenue" />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid" :aria-busy="loading && !loaded">
      <StatTile label="Commission" :value="loaded ? formatCentavos(totals.commission) : '—'" />
      <StatTile label="Paid by Drivers" :value="loaded ? formatCentavos(totals.paid) : '—'" />
      <StatTile label="Credits Sold" :value="loaded ? totals.credits.toLocaleString() : '—'" />
      <StatTile label="Top-ups" :value="loaded ? totals.topUps.toLocaleString() : '—'" />
    </div>

    <div class="surface-card overflow-hidden">
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Day</th>
            <th class="py-2.5 px-4 text-end">Top-ups</th>
            <th class="py-2.5 px-4 text-end">Credits Sold</th>
            <th class="py-2.5 px-4 text-end">Paid by Drivers</th>
            <th class="py-2.5 px-4 text-end">Commission</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr v-for="row in rows" :key="row.day" class="hover:bg-neutral-50/70 transition-colors">
            <td class="py-3 px-4 font-semibold text-neutral-900">
              {{ formatReportDay(row.day) }}
            </td>
            <td data-label="Top-ups" class="py-3 px-4 text-end tabular-nums">
              {{ row.top_ups.toLocaleString() }}
            </td>
            <td data-label="Credits Sold" class="py-3 px-4 text-end tabular-nums">
              {{ row.credits.toLocaleString() }}
            </td>
            <td data-label="Paid by Drivers" class="py-3 px-4 text-end tabular-nums">
              {{ formatCentavos(row.paid_amount) }}
            </td>
            <td
              data-label="Commission"
              class="py-3 px-4 text-end font-semibold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.commission_amount) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="rows.length === 0"
            :colspan="5"
            :loading="loading && !loaded"
            :title="loading && !loaded ? 'Loading report…' : 'No approved top-ups in this period'"
            :description="loading && !loaded ? undefined : 'Approved credit top-ups appear here.'"
          />
        </tbody>
      </DataTable>
    </div>
  </div>
</template>
