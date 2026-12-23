<script setup lang="ts">
import { computed } from 'vue'
import { Icon } from '@iconify/vue'
import type { SortDirection } from '@/shared/table/use-data-table'

const props = withDefaults(
  defineProps<{
    label: string
    direction: SortDirection | null
    align?: 'start' | 'end'
  }>(),
  {
    align: 'start',
  },
)

const emit = defineEmits<{
  (e: 'sort'): void
}>()

const ariaSort = computed(() => {
  if (props.direction === 'asc') return 'ascending'
  if (props.direction === 'desc') return 'descending'
  return 'none'
})

const indicatorIcon = computed(() => {
  if (props.direction === 'asc') return 'lucide:arrow-up'
  if (props.direction === 'desc') return 'lucide:arrow-down'
  return 'lucide:chevrons-up-down'
})
</script>

<template>
  <th class="py-3 px-4" :class="align === 'end' ? 'text-end' : ''" :aria-sort="ariaSort">
    <button
      type="button"
      class="group -mx-1 inline-flex min-h-6 items-center gap-1 rounded-md px-1 uppercase font-semibold transition-colors cursor-pointer hover:text-neutral-900"
      :class="[direction ? 'text-neutral-900' : '', align === 'end' ? 'flex-row-reverse' : '']"
      @click="emit('sort')"
    >
      <span>{{ label }}</span>
      <Icon
        :icon="indicatorIcon"
        class="text-[11px] shrink-0 transition-colors"
        :class="direction ? 'text-neutral-900' : 'text-neutral-300 group-hover:text-neutral-500'"
        aria-hidden="true"
      />
    </button>
  </th>
</template>
