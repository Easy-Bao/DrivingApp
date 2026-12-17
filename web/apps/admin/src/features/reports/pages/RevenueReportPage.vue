<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  DEFAULT_REPORT_RANGE,
  REPORT_RANGE_LABELS,
  ReportFilterBar,
  formatReportDay,
  useReport,
  type ReportRange,
  type RevenueDayRow,
} from '@/features/reports'
import { EmptyTableRow, LoadErrorBanner, PageHeader, exportToCsv, formatCentavos } from '@/shared'

const range = ref<ReportRange>(DEFAULT_REPORT_RANGE)
const { rows, loaded, loading, error, refresh } = useReport<RevenueDayRow>('revenue', range)

const totals = computed(() =>
  rows.value.reduce(
    (sum, row) => ({
      gross: sum.gross + row.gross_paid,
      commission: sum.commission + row.commission,
      payout: sum.payout + row.driver_payout,
      unconfirmed: sum.unconfirmed + row.unconfirmed,
    }),
    { gross: 0, commission: 0, payout: 0, unconfirmed: 0 },
  ),
)

function exportRows() {
  exportToCsv(
    `easyride-revenue-${range.value}`,
    [
      'Day',
      'Completed Trips',
      'Paid Trips',
      'Fares Paid PHP',
      'Commission PHP',
      'Driver Payout PHP',
      'Unconfirmed PHP',
    ],
    rows.value.map((row) => [
      row.day,
      row.completed,
      row.paid,
      (row.gross_paid / 100).toFixed(2),
      (row.commission / 100).toFixed(2),
      (row.driver_payout / 100).toFixed(2),
      (row.unconfirmed / 100).toFixed(2),
    ]),
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Revenue"
      description="Fares paid in cash, commission and driver payout per day of completion."
    />

    <ReportFilterBar v-model:range="range" :can-export="rows.length > 0" @export="exportRows" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="grid grid-cols-2 lg:grid-cols-4 gap-4" :aria-busy="loading && !loaded">
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Fares Paid</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totals.gross) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Commission</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totals.commission) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Driver Payout</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totals.payout) : '—' }}
        </div>
      </div>
      <div class="bg-white border border-neutral-200 p-4 rounded-xl shadow-card">
        <span class="text-xs font-medium text-neutral-500">Unconfirmed Cash</span>
        <div class="text-xl font-bold font-mono tabular-nums text-neutral-900 mt-1">
          {{ loaded ? formatCentavos(totals.unconfirmed) : '—' }}
        </div>
      </div>
    </div>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="overflow-x-auto">
        <table class="min-w-[820px] w-full text-left text-xs" :aria-busy="loading && !loaded">
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Day</th>
              <th class="py-3 px-4 text-right">Paid Trips</th>
              <th class="py-3 px-4 text-right">Fares Paid</th>
              <th class="py-3 px-4 text-right">Commission</th>
              <th class="py-3 px-4 text-right">Driver Payout</th>
              <th class="py-3 px-4 text-right">Unconfirmed</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr v-for="row in rows" :key="row.day" class="hover:bg-neutral-50/70 transition-colors">
              <td class="py-3 px-4 font-semibold text-neutral-900">
                {{ formatReportDay(row.day) }}
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">
                {{ row.paid }} / {{ row.completed }}
              </td>
              <td class="py-3 px-4 text-right font-mono font-bold tabular-nums text-neutral-900">
                {{ formatCentavos(row.gross_paid) }}
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">
                {{ formatCentavos(row.commission) }}
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums">
                {{ formatCentavos(row.driver_payout) }}
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums text-neutral-600">
                {{ formatCentavos(row.unconfirmed) }}
              </td>
            </tr>
            <EmptyTableRow
              v-if="rows.length === 0"
              :colspan="6"
              :loading="loading && !loaded"
              icon="lucide:trending-up"
              :title="loading && !loaded ? 'Loading report…' : 'No completed trips in this period'"
              :description="
                loading && !loaded
                  ? undefined
                  : `Nothing was completed in: ${REPORT_RANGE_LABELS[range]}.`
              "
            />
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>
