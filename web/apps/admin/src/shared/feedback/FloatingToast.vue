<script setup lang="ts">
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'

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
    <AnimatePresence>
      <motion.div
        v-if="message"
        key="floating-toast"
        role="status"
        aria-live="polite"
        :initial="{ opacity: 0, y: 20 }"
        :animate="{ opacity: 1, y: 0 }"
        :exit="{ opacity: 0, y: 16 }"
        :transition="{ type: 'spring', stiffness: 460, damping: 32 }"
        class="fixed bottom-4 inset-x-0 z-[60] flex justify-center pointer-events-none"
      >
        <div
          class="bg-neutral-900 text-white rounded-full ring-1 ring-white/10 shadow-overlay ps-3 pe-3.5 py-2 text-xs font-sans font-medium inline-flex items-center gap-2 whitespace-nowrap"
        >
          <Icon :icon="icon" class="h-3.5 w-3.5 text-emerald-400 shrink-0" aria-hidden="true" />
          <span>{{ message }}</span>
        </div>
      </motion.div>
    </AnimatePresence>
  </Teleport>
</template>
