<script setup lang="ts">
import { DEFAULT_REPORT_RANGE } from '@/features/reports/composables/use-reports'
import { REPORT_RANGE_LABELS } from '@/features/reports/domain/report-labels'
import type { ReportRange } from '@/features/reports/types'
import { BaseSelect } from '@/shared'

withDefaults(defineProps<{ showRange?: boolean; canExport?: boolean }>(), {
  showRange: true,
  canExport: true,
})

const range = defineModel<ReportRange>('range', { default: DEFAULT_REPORT_RANGE })

const emit = defineEmits<{ (e: 'export'): void }>()

const rangeOptions = (Object.keys(REPORT_RANGE_LABELS) as ReportRange[]).map((value) => ({
  label: REPORT_RANGE_LABELS[value],
  value,
}))
</script>

<template>
  <div
    class="bg-white border border-neutral-200 p-4 flex flex-col sm:flex-row sm:items-end sm:justify-between gap-4 rounded-xl shadow-card"
  >
    <div v-if="showRange" class="w-full sm:w-56">
      <div class="text-[11px] font-semibold text-neutral-500 uppercase tracking-wider mb-1">
        Period
      </div>
      <BaseSelect
        v-model="range"
        :full-width="true"
        aria-label="Report period"
        :options="rangeOptions"
      />
    </div>
    <slot v-else />

    <button
      type="button"
      class="px-3 py-1.5 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed self-start sm:self-auto"
      :disabled="!canExport"
      @click="emit('export')"
    >
      Download CSV
    </button>
  </div>
</template>
