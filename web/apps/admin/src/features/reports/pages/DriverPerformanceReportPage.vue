<script setup lang="ts">
import { ref } from 'vue'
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
} from '@/shared'

const range = ref<ReportRange>(DEFAULT_REPORT_RANGE)
const { rows, loaded, loading, error, refresh } = useReport<DriverPerformanceRow>('drivers', range)

function ratingLabel(row: DriverPerformanceRow): string {
  return row.ratings > 0 ? `${row.rating.toFixed(2)} ★ (${row.ratings})` : 'No ratings'
}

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
  <div class="space-y-6">
    <PageHeader
      title="Driver Performance"
      description="Trips, cancellations, offers won and ratings for drivers active in the period."
    />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead
          class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
        >
          <tr>
            <th class="py-3 px-4">Driver</th>
            <th class="py-3 px-4 text-end">Completed</th>
            <th class="py-3 px-4 text-end">Driver Cancels</th>
            <th class="py-3 px-4 text-end">Fares</th>
            <th class="py-3 px-4 text-end">Offers Won</th>
            <th class="py-3 px-4 text-end">Rating</th>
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
              <div class="text-[11px] font-mono text-neutral-500">
                {{ [`DRV-${row.driver_id}`, row.plate_number].filter(Boolean).join(' · ') }}
              </div>
            </td>
            <td data-label="Completed" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.completed }}
            </td>
            <td data-label="Driver Cancels" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.driver_cancelled }}
            </td>
            <td
              data-label="Fares"
              class="py-3 px-4 text-end font-mono font-bold tabular-nums text-neutral-900"
            >
              {{ formatCentavos(row.completed_fares) }}
            </td>
            <td data-label="Offers Won" class="py-3 px-4 text-end font-mono tabular-nums">
              {{ row.offers_won }} / {{ row.offers }}
              <span class="text-neutral-500">({{ percent(row.offers_won, row.offers) }})</span>
            </td>
            <td data-label="Rating" class="py-3 px-4 text-end font-mono text-neutral-800">
              {{ ratingLabel(row) }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="rows.length === 0"
            :colspan="6"
            :loading="loading && !loaded"
            illustration="emptyList"
            :title="loading && !loaded ? 'Loading report…' : 'No driver activity in this period'"
            :description="
              loading && !loaded
                ? undefined
                : `No trips or offers in: ${REPORT_RANGE_LABELS[range]}.`
            "
          />
        </tbody>
      </DataTable>
    </div>
  </div>
</template>
