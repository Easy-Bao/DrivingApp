<script setup lang="ts">
import { RouterLink } from 'vue-router'

defineProps<{ onDark?: boolean }>()
</script>

<template>
  <RouterLink
    :to="{ path: '/download', query: { role: 'driver' } }"
    class="inline-flex min-h-12 w-fit shrink-0 items-center rounded-full px-6 text-sm font-semibold transition-[background-color,scale] duration-150 active:scale-[0.98]"
    :class="
      onDark
        ? 'bg-white text-neutral-950 hover:bg-neutral-200 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white'
        : 'bg-neutral-950 text-white hover:bg-neutral-800'
    "
  >
    Get Driver App
  </RouterLink>
</template>
