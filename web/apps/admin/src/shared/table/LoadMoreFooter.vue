<script setup lang="ts">
defineProps<{
  canLoadMore: boolean
  loading?: boolean
  error?: string | null
  shownCount: number
  noun: string
}>()

const emit = defineEmits<{
  (e: 'load-more'): void
}>()
</script>

<template>
  <div
    v-if="canLoadMore || error"
    class="px-4 pb-4 pt-1 flex flex-wrap items-center justify-between gap-3 text-[11px] text-neutral-500"
  >
    <span v-if="error" role="alert" class="text-rose-700">{{ error }}</span>
    <span v-else class="tabular-nums">
      Showing {{ shownCount }} {{ noun }}. Older ones are available.
    </span>
    <button
      type="button"
      class="h-8 px-3 rounded-lg text-xs font-semibold text-neutral-800 bg-white border border-neutral-200 shadow-xs hover:bg-neutral-50 disabled:opacity-50 disabled:cursor-not-allowed cursor-pointer press"
      :disabled="loading"
      :aria-busy="loading"
      @click="emit('load-more')"
    >
      {{ loading ? 'Loading…' : error ? 'Try again' : 'Load more' }}
    </button>
  </div>
</template>
