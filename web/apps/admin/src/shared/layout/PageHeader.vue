<script setup lang="ts">
defineProps<{
  title: string
  description?: string
}>()
</script>

<template>
  <header class="flex flex-col sm:flex-row sm:items-end sm:justify-between gap-3 sm:gap-6 pb-1">
    <div class="min-w-0">
      <h1
        class="text-[22px] sm:text-[26px] font-semibold tracking-tight leading-tight text-neutral-950 text-balance"
      >
        {{ title }}
      </h1>
      <p
        v-if="description"
        class="text-[13px] sm:text-sm text-neutral-500 mt-1.5 max-w-3xl leading-relaxed text-pretty"
      >
        {{ description }}
      </p>
    </div>
    <div v-if="$slots.actions" class="flex flex-wrap items-center gap-2 shrink-0">
      <slot name="actions" />
    </div>
  </header>
</template>
