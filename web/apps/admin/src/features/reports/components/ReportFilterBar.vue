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
  <div class="flex flex-wrap items-center justify-between gap-3">
    <div v-if="showRange" class="w-full sm:w-52">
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
      class="h-8 px-3 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
      :disabled="!canExport"
      @click="emit('export')"
    >
      Download CSV
    </button>
  </div>
</template>
