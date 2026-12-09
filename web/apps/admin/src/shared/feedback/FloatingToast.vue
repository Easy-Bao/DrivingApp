<script setup lang="ts">
import { Icon } from '@iconify/vue'

withDefaults(
  defineProps<{
    message: string | null
    icon?: string
  }>(),
  {
    icon: 'lucide:check',
  },
)
</script>

<template>
  <Teleport to="body">
    <Transition name="toast">
      <div
        v-if="message"
        role="status"
        aria-live="polite"
        class="fixed bottom-4 inset-x-0 z-[60] flex justify-center pointer-events-none"
      >
        <div
          class="bg-neutral-900 text-white rounded-full ring-1 ring-white/10 shadow-overlay pl-3 pr-3.5 py-2 text-xs font-sans font-medium inline-flex items-center gap-2 whitespace-nowrap"
        >
          <Icon :icon="icon" class="h-3.5 w-3.5 text-emerald-400 shrink-0" aria-hidden="true" />
          <span>{{ message }}</span>
        </div>
      </div>
    </Transition>
  </Teleport>
</template>
