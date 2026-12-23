<script setup lang="ts">
defineProps<{
  label: string
  value: string | number
  tone?: 'danger' | 'success'
}>()
</script>

<template>
  <div class="@container surface-card p-4 min-w-0">
    <div class="text-xs font-medium text-neutral-500">{{ label }}</div>
    <div
      class="mt-1 text-[clamp(1rem,13cqi,1.25rem)] leading-7 font-bold tabular-nums wrap-anywhere"
      :class="
        tone === 'danger'
          ? 'text-rose-700'
          : tone === 'success'
            ? 'text-emerald-700'
            : 'text-neutral-900'
      "
    >
      {{ value }}
    </div>
    <div v-if="$slots.default" class="mt-0.5 text-[11px] text-neutral-500 tabular-nums">
      <slot />
    </div>
  </div>
</template>
