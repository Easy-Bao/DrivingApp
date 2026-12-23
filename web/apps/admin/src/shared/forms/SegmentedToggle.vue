<script setup lang="ts" generic="T extends string">
import { useId } from 'vue'
import { motion } from 'motion-v'

export interface SegmentedOption<V extends string> {
  label: string
  value: V
}

defineProps<{
  modelValue: T
  options: readonly SegmentedOption<T>[]
  ariaLabel?: string
}>()

const emit = defineEmits<{
  (e: 'update:modelValue', value: T): void
}>()

const indicatorId = `segmented-${useId()}`
</script>

<template>
  <div
    role="group"
    :aria-label="ariaLabel"
    class="inline-flex max-w-full flex-wrap items-center gap-0.5 p-0.5 rounded-lg bg-neutral-100 ring-1 ring-inset ring-neutral-200/70"
  >
    <button
      v-for="option in options"
      :key="option.value"
      type="button"
      :aria-pressed="modelValue === option.value"
      class="relative px-2.5 h-7 rounded-md text-[11px] font-semibold transition-colors cursor-pointer whitespace-nowrap"
      :class="
        modelValue === option.value ? 'text-neutral-900' : 'text-neutral-500 hover:text-neutral-900'
      "
      @click="emit('update:modelValue', option.value)"
    >
      <motion.span
        v-if="modelValue === option.value"
        :layout-id="indicatorId"
        class="absolute inset-0 rounded-md bg-white shadow-sm ring-1 ring-neutral-950/5"
        :transition="{ type: 'spring', duration: 0.35, bounce: 0.15 }"
      />
      <span class="relative">{{ option.label }}</span>
    </button>
  </div>
</template>
