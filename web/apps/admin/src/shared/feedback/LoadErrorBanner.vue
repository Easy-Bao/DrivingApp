<script setup lang="ts">
defineProps<{
  message: string | null
  retrying?: boolean
}>()

const emit = defineEmits<{
  (e: 'retry'): void
}>()
</script>

<template>
  <div
    v-if="message"
    role="alert"
    class="px-4 py-3 flex flex-wrap items-center justify-between gap-3 text-sm text-rose-800 bg-rose-50 border border-rose-200 rounded-xl"
  >
    <span>{{ message }}</span>
    <button
      type="button"
      class="h-8 px-3 rounded-lg text-xs font-semibold bg-white border border-rose-200 hover:bg-rose-100 transition-colors cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
      :disabled="retrying"
      @click="emit('retry')"
    >
      {{ retrying ? 'Retrying…' : 'Try again' }}
    </button>
  </div>
</template>
