<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  DEFAULT_REPORT_RANGE,
  ReportFilterBar,
  formatReportMonth,
  percent,
  useReport,
  type ReportRange,
  type RiderCohortRow,
} from '@/features/reports'
import {
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  StatTile,
  exportToCsv,
  formatCentavos,
} from '@/shared'

const range = ref<ReportRange>(DEFAULT_REPORT_RANGE)
const { rows, loaded, loading, error, refresh } = useReport<RiderCohortRow>('riders', range)

const totals = computed(() =>
  rows.value.reduce(
    (sum, row) => ({
      riders: sum.riders + row.riders,
      active: sum.active + row.active_riders,
      spend: sum.spend + row.spend,
    }),
    { riders: 0, active: 0, spend: 0 },
  ),
)

function exportRows() {
  exportToCsv(
    `easyride-rider-activity-${range.value}`,
    ['Signup Month', 'Riders', 'Active Riders', 'Completed Trips', 'Cancelled Trips', 'Spend PHP'],
    rows.value.map((row) => [
      row.cohort,
      row.riders,
      row.active_riders,
      row.completed,
      row.cancelled,
      (row.spend / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Rider Activity"
      description="Riders grouped by signup month, and how many took a trip in the period."
    />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid" :aria-busy="loading && !loaded">
      <StatTile label="Riders" :value="loaded ? totals.riders.toLocaleString() : '—'" />
      <StatTile label="Active in Period" :value="loaded ? totals.active.toLocaleString() : '—'"
        ><template v-if="loaded" #default>{{
          percent(totals.active, totals.riders)
        }}</template></StatTile
      >
      <StatTile label="Rider Spend" :value="loaded ? formatCentavos(totals.spend) : '—'" />
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Signup Month</th>
            <th class="py-3 px-4 text-end">Riders</th>
            <th class="py-3 px-4 text-end">Active</th>
            <th class="py-3 px-4 text-end">Completed</th>
            <th class="py-3 px-4 text-end">Cancelled</th>
            <th class="py-3 px-4 text-end">Spend</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="row in rows"
            :key="row.cohort"
            class="hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4 font-semibold text-neutral-900">
              {{ formatReportMonth(row.cohort) }}
            </td>
            <td data-label="Riders" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.riders }}
            </td>
            <td data-label="Active" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.active_riders }}
              <span class="text-neutral-500">({{ percent(row.active_riders, row.riders) }})</span>
            </td>
            <td data-label="Completed" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.completed }}
            </td>
            <td data-label="Cancelled" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.cancelled }}
            </td>
            <td
              data-label="Spend"
              class="py-3 px-4 text-end font-mono font-bold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.spend) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="rows.length === 0"
            :colspan="6"
            :loading="loading && !loaded"
            illustration="emptyList"
            :title="loading && !loaded ? 'Loading report…' : 'No riders yet'"
            :description="loading && !loaded ? undefined : 'Cohorts appear once riders sign up.'"
          />
        </tbody>
      </DataTable>
    </div>
  </div>
</template>
