<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  CANCELLED_BY_LABELS,
  DEFAULT_REPORT_RANGE,
  REPORT_RANGE_LABELS,
  RESPONSIBILITY_REPORT_LABELS,
  ReportFilterBar,
  humanizeKey,
  percent,
  useReport,
  type CancellationRow,
  type ReportRange,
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
const { rows, loaded, loading, error, refresh } = useReport<CancellationRow>('cancellations', range)

const total = computed(() => rows.value.reduce((sum, row) => sum + row.cancellations, 0))
const byParty = computed(() => {
  const counts: Record<string, number> = {}
  for (const row of rows.value) {
    counts[row.cancelled_by] = (counts[row.cancelled_by] ?? 0) + row.cancellations
  }
  return Object.entries(counts).sort((left, right) => right[1] - left[1])
})

function responsibilityLabel(value: string): string {
  return RESPONSIBILITY_REPORT_LABELS[value] ?? humanizeKey(value)
}

function exportRows() {
  exportToCsv(
    `easyride-cancellations-${range.value}`,
    ['Reason', 'Cancelled By', 'Responsibility', 'Cancellations', 'Share', 'Fares Lost PHP'],
    rows.value.map((row) => [
      humanizeKey(row.reason),
      CANCELLED_BY_LABELS[row.cancelled_by] ?? row.cancelled_by,
      responsibilityLabel(row.responsibility),
      row.cancellations,
      percent(row.cancellations, total.value),
      (row.lost_fares / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Cancellations"
      description="Why trips were cancelled, who cancelled them and who was responsible."
    />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="stat-grid" :aria-busy="loading && !loaded">
      <StatTile label="Cancelled Trips" :value="loaded ? total.toLocaleString() : '—'" />
      <StatTile
        v-for="[party, count] in byParty"
        :key="party"
        :label="`By ${CANCELLED_BY_LABELS[party] ?? party}`"
        :value="count"
        >{{ percent(count, total) }}</StatTile
      >
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Reason</th>
            <th class="py-3 px-4">Cancelled By</th>
            <th class="py-3 px-4">Responsibility</th>
            <th class="py-3 px-4 text-end">Trips</th>
            <th class="py-3 px-4 text-end">Share</th>
            <th class="py-3 px-4 text-end">Fares Lost</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="row in rows"
            :key="`${row.reason}-${row.cancelled_by}-${row.responsibility}`"
            class="hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4 font-semibold text-neutral-900">
              {{ humanizeKey(row.reason) }}
            </td>
            <td data-label="Cancelled By" class="py-3 px-4 text-neutral-700">
              {{ CANCELLED_BY_LABELS[row.cancelled_by] ?? row.cancelled_by }}
            </td>
            <td data-label="Responsibility" class="py-3 px-4 text-neutral-700">
              {{ responsibilityLabel(row.responsibility) }}
            </td>
            <td data-label="Trips" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.cancellations }}
            </td>
            <td
              data-label="Share"
              class="py-3 px-4 text-end font-mono tabular-nums text-neutral-600"
            >
              {{ percent(row.cancellations, total) }}
            </td>
            <td data-label="Fares Lost" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ formatCentavos(row.lost_fares) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="rows.length === 0"
            :colspan="6"
            :loading="loading && !loaded"
            illustration="emptyList"
            :title="loading && !loaded ? 'Loading report…' : 'No cancellations in this period'"
            :description="
              loading && !loaded
                ? undefined
                : `No trips were cancelled in: ${REPORT_RANGE_LABELS[range]}.`
            "
          />
        </tbody>
      </DataTable>
    </div>
  </div>
</template>
