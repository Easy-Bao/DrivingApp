<script setup lang="ts">
import { computed } from 'vue'

export type BadgeTone = 'success' | 'warning' | 'danger' | 'info' | 'neutral'

const props = withDefaults(
  defineProps<{
    label: string
    tone?: BadgeTone
  }>(),
  {
    tone: 'neutral',
  },
)

const toneClasses = computed(() => {
  switch (props.tone) {
    case 'success':
      return 'bg-emerald-100 text-emerald-800 ring-emerald-200'
    case 'warning':
      return 'bg-amber-100 text-amber-800 ring-amber-200'
    case 'danger':
      return 'bg-rose-100 text-rose-800 ring-rose-200'
    case 'info':
      return 'bg-sky-100 text-sky-800 ring-sky-200'
    default:
      return 'bg-neutral-100 text-neutral-700 ring-neutral-200'
  }
})
</script>

<template>
  <span
    class="inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-semibold leading-4 ring-1 ring-inset whitespace-nowrap"
    :class="toneClasses"
  >
    {{ label }}
  </span>
</template>
