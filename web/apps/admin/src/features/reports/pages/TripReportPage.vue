<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  DEFAULT_REPORT_RANGE,
  REPORT_RANGE_LABELS,
  ReportFilterBar,
  formatReportDay,
  percent,
  useReport,
  type ReportRange,
  type TripDayRow,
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
const { rows, loaded, loading, error, refresh } = useReport<TripDayRow>('trips', range)

const totals = computed(() =>
  rows.value.reduce(
    (sum, row) => ({
      requested: sum.requested + row.requested,
      completed: sum.completed + row.completed,
      cancelled: sum.cancelled + row.cancelled,
      fares: sum.fares + row.completed_fares,
    }),
    { requested: 0, completed: 0, cancelled: 0, fares: 0 },
  ),
)

function exportRows() {
  exportToCsv(
    `easyride-trips-${range.value}`,
    ['Day', 'Requested', 'Completed', 'Cancelled', 'Distance km', 'Completed Fares PHP'],
    rows.value.map((row) => [
      row.day,
      row.requested,
      row.completed,
      row.cancelled,
      row.distance_km,
      (row.completed_fares / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader title="Trips" description="Trip requests, completions and fares per day." />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid" :aria-busy="loading && !loaded">
      <StatTile label="Requested" :value="loaded ? totals.requested.toLocaleString() : '—'" />
      <StatTile label="Completed" :value="loaded ? totals.completed.toLocaleString() : '—'"
        ><template v-if="loaded" #default>{{
          percent(totals.completed, totals.requested)
        }}</template></StatTile
      >
      <StatTile label="Cancelled" :value="loaded ? totals.cancelled.toLocaleString() : '—'" />
      <StatTile label="Completed Fares" :value="loaded ? formatCentavos(totals.fares) : '—'" />
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Day</th>
            <th class="py-3 px-4 text-end">Requested</th>
            <th class="py-3 px-4 text-end">Completed</th>
            <th class="py-3 px-4 text-end">Cancelled</th>
            <th class="py-3 px-4 text-end">Distance</th>
            <th class="py-3 px-4 text-end">Completed Fares</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr v-for="row in rows" :key="row.day" class="hover:bg-neutral-50/70 transition-colors">
            <td class="py-3 px-4 font-semibold text-neutral-900">
              {{ formatReportDay(row.day) }}
            </td>
            <td data-label="Requested" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.requested }}
            </td>
            <td data-label="Completed" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.completed }}
            </td>
            <td data-label="Cancelled" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.cancelled }}
            </td>
            <td
              data-label="Distance"
              class="py-3 px-4 text-end font-mono tabular-nums text-neutral-600"
            >
              {{ row.distance_km.toLocaleString() }} km
            </td>
            <td
              data-label="Completed Fares"
              class="py-3 px-4 text-end font-mono font-bold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.completed_fares) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="rows.length === 0"
            :colspan="6"
            :loading="loading && !loaded"
            illustration="emptyList"
            :title="loading && !loaded ? 'Loading report…' : 'No trips in this period'"
            :description="
              loading && !loaded
                ? undefined
                : `Nothing was requested in: ${REPORT_RANGE_LABELS[range]}.`
            "
          />
        </tbody>
      </DataTable>
    </div>
  </div>
</template>
