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
import { EmptyTableRow, LoadErrorBanner, PageHeader, exportToCsv, formatCentavos } from '@/shared'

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

    <div class="grid grid-cols-1 sm:grid-cols-3 gap-4" :aria-busy="loading && !loaded">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Riders</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? totals.riders.toLocaleString() : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Active in Period</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          <template v-if="loaded">
            {{ totals.active.toLocaleString() }}
            <span class="text-xs font-medium text-neutral-500">
              {{ percent(totals.active, totals.riders) }}
            </span>
          </template>
          <template v-else>—</template>
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Rider Spend</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totals.spend) : '—' }}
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
              <th class="py-3 px-4">Signup Month</th>
              <th class="py-3 px-4 text-right">Riders</th>
              <th class="py-3 px-4 text-right">Active</th>
              <th class="py-3 px-4 text-right">Completed</th>
              <th class="py-3 px-4 text-right">Cancelled</th>
              <th class="py-3 px-4 text-right">Spend</th>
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
              <td class="py-3 px-4 text-right font-mono tabular-nums">{{ row.riders }}</td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">
                {{ row.active_riders }}
                <span class="text-neutral-500">({{ percent(row.active_riders, row.riders) }})</span>
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">{{ row.completed }}</td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">{{ row.cancelled }}</td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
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
        </table>
      </div>
    </div>
  </div>
</template>
