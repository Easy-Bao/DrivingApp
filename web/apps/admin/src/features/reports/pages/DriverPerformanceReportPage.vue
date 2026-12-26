<script setup lang="ts">
import { Icon } from '@iconify/vue'
import {
  DEFAULT_REPORT_RANGE,
  REPORT_RANGE_LABELS,
  ReportFilterBar,
  percent,
  useReport,
  type DriverPerformanceRow,
  type ReportRange,
} from '@/features/reports'
import {
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  exportToCsv,
  formatCentavos,
  useUrlQuery,
} from '@/shared'

const range = useUrlQuery<ReportRange>('range', DEFAULT_REPORT_RANGE, (raw) =>
  raw in REPORT_RANGE_LABELS ? (raw as ReportRange) : DEFAULT_REPORT_RANGE,
)
const { rows, loaded, loading, error, refresh } = useReport<DriverPerformanceRow>('drivers', range)

function exportRows() {
  exportToCsv(
    `easyride-driver-performance-${range.value}`,
    [
      'Driver ID',
      'Driver',
      'Plate',
      'Completed',
      'Driver Cancellations',
      'Fares PHP',
      'Offers',
      'Offers Won',
      'Rating',
      'Ratings',
    ],
    rows.value.map((row) => [
      `DRV-${row.driver_id}`,
      row.name,
      row.plate_number,
      row.completed,
      row.driver_cancelled,
      (row.completed_fares / 100).toFixed(2),
      row.offers,
      row.offers_won,
      row.ratings > 0 ? row.rating.toFixed(2) : '',
      row.ratings,
    ]),
  )
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Driver Performance" />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4 text-end">Completed</th>
            <th class="py-2.5 px-4 text-end">Driver Cancels</th>
            <th class="py-2.5 px-4 text-end">Fares</th>
            <th class="py-2.5 px-4 text-end">Offers Won</th>
            <th class="py-2.5 px-4 text-end">Rating</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100">
          <tr
            v-for="row in rows"
            :key="row.driver_id"
            class="hover:bg-neutral-50/70 transition-colors"
          >
            <td class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ row.name || 'Driver' }}</div>
              <div
                class="flex flex-wrap items-center gap-x-2 text-[11px] font-mono text-neutral-500"
              >
                <span>DRV-{{ row.driver_id }}</span>
                <span v-if="row.plate_number">{{ row.plate_number }}</span>
              </div>
            </td>
            <td data-label="Completed" class="py-3 px-4 text-end tabular-nums">
              {{ row.completed }}
            </td>
            <td data-label="Driver Cancels" class="py-3 px-4 text-end tabular-nums">
              {{ row.driver_cancelled }}
            </td>
            <td
              data-label="Fares"
              class="py-3 px-4 text-end font-semibold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.completed_fares) }}
            </td>
            <td data-label="Offers Won" class="py-3 px-4 text-end tabular-nums">
              {{ row.offers_won }} / {{ row.offers }}
              <span class="text-neutral-500">({{ percent(row.offers_won, row.offers) }})</span>
            </td>
            <td data-label="Rating" class="py-3 px-4 text-end tabular-nums text-neutral-800">
              <span v-if="row.ratings > 0" class="inline-flex items-center justify-end gap-1">
                <span>{{ row.rating.toFixed(2) }}</span>
                <Icon icon="lucide:star" class="text-xs text-neutral-500" aria-hidden="true" />
                <span class="text-neutral-500">({{ row.ratings }})</span>
              </span>
              <span v-else class="text-neutral-500">No ratings</span>
            </td>
          </tr>
          <EmptyTableRow
            v-if="rows.length === 0"
            :colspan="6"
            :loading="loading && !loaded"
            :title="loading && !loaded ? 'Loading report…' : 'No driver activity in this period'"
            :description="
              loading && !loaded
                ? undefined
                : `No trips or offers in ${REPORT_RANGE_LABELS[range]}.`
            "
          />
        </tbody>
      </DataTable>
    </div>
  </div>
</template>
