<script setup lang="ts">
defineProps<{
  tone: 'pickup' | 'dropoff'
}>()
</script>

<template>
  <svg
    viewBox="0 0 24 24"
    :class="tone === 'pickup' ? 'text-neutral-950' : 'text-emerald-600'"
    aria-hidden="true"
  >
    <path
      d="M12 1.6a8.3 8.3 0 0 0-6.4 13.6l5.7 6.7a.9.9 0 0 0 1.4 0l5.7-6.7A8.3 8.3 0 0 0 12 1.6Z"
      fill="currentColor"
    />
    <circle cx="12" cy="9.9" r="3.1" fill="#fff" />
  </svg>
</template>
