<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  DEFAULT_REPORT_RANGE,
  REPORT_RANGE_LABELS,
  ReportFilterBar,
  formatHourWindow,
  percent,
  useReport,
  type PeakHourRow,
  type ReportRange,
} from '@/features/reports'
import { EmptyTableRow, LoadErrorBanner, PageHeader, exportToCsv, formatCentavos } from '@/shared'

const range = ref<ReportRange>(DEFAULT_REPORT_RANGE)
const { rows, loaded, loading, error, refresh, timezone } = useReport<PeakHourRow>(
  'peak-hours',
  range,
)

const busiest = computed(() =>
  rows.value.reduce<PeakHourRow | null>(
    (top, row) => (!top || row.requested > top.requested ? row : top),
    null,
  ),
)
const maxRequested = computed(() => busiest.value?.requested ?? 0)

function barWidth(row: PeakHourRow): string {
  return maxRequested.value > 0
    ? `${Math.round((row.requested / maxRequested.value) * 100)}%`
    : '0%'
}

function exportRows() {
  exportToCsv(
    `easyride-peak-hours-${range.value}`,
    ['Hour', 'Requested', 'Completed', 'Cancelled', 'Average Fare PHP'],
    rows.value.map((row) => [
      formatHourWindow(row.hour),
      row.requested,
      row.completed,
      row.cancelled,
      (row.average_fare / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader title="Peak Hours" description="When riders request trips, by hour of the day." />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <p v-if="busiest" class="text-xs text-neutral-600">
      Busiest hour:
      <span class="font-semibold text-neutral-900">{{ formatHourWindow(busiest.hour) }}</span> with
      {{ busiest.requested }} requests<template v-if="timezone"> ({{ timezone }})</template>.
    </p>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="overflow-x-auto">
        <table class="min-w-[760px] w-full text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Hour</th>
              <th class="py-3 px-4 w-1/3">Requests</th>
              <th class="py-3 px-4 text-right">Completed</th>
              <th class="py-3 px-4 text-right">Cancelled</th>
              <th class="py-3 px-4 text-right">Average Fare</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="row in rows"
              :key="row.hour"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3 px-4 font-semibold text-neutral-900 whitespace-nowrap">
                {{ formatHourWindow(row.hour) }}
              </td>
              <td class="py-3 px-4">
                <div class="flex items-center gap-2">
                  <div class="h-2 flex-1 bg-neutral-100 rounded-full overflow-hidden">
                    <div
                      class="h-full bg-neutral-800 rounded-full"
                      :style="{ width: barWidth(row) }"
                    />
                  </div>
                  <span class="font-mono tabular-nums w-8 text-right">{{ row.requested }}</span>
                </div>
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">
                {{ row.completed }}
                <span class="text-neutral-500">({{ percent(row.completed, row.requested) }})</span>
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">{{ row.cancelled }}</td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">
                {{ row.completed > 0 ? formatCentavos(row.average_fare) : '—' }}
              </td>
            </tr>
            <EmptyTableRow
              v-if="rows.length === 0"
              :colspan="5"
              :loading="loading && !loaded"
              illustration="emptyList"
              :title="loading && !loaded ? 'Loading report…' : 'No requests in this period'"
              :description="
                loading && !loaded
                  ? undefined
                  : `Nothing was requested in: ${REPORT_RANGE_LABELS[range]}.`
              "
            />
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>
