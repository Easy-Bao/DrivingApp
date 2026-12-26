<script setup lang="ts">
import { computed, watch } from 'vue'
import { useTimeoutFn } from '@vueuse/core'
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'

export type ToastTone = 'info' | 'success' | 'warning' | 'error'

const props = withDefaults(
  defineProps<{
    message: string | null
    tone?: ToastTone
    duration?: number
  }>(),
  {
    tone: 'info',
    duration: 3500,
  },
)

const emit = defineEmits<{
  (e: 'dismiss'): void
}>()

const dismissTimer = useTimeoutFn(
  () => emit('dismiss'),
  () => props.duration,
  {
    immediate: false,
  },
)

watch(
  [() => props.message, () => props.duration],
  ([message, duration]) => {
    dismissTimer.stop()
    if (message && duration > 0) dismissTimer.start()
  },
  { immediate: true },
)

const iconClasses = computed(() => {
  switch (props.tone) {
    case 'success':
      return 'text-emerald-400'
    case 'warning':
      return 'text-amber-400'
    case 'error':
      return 'text-rose-400'
    default:
      return 'text-neutral-300'
  }
})

const iconName = computed(() => {
  switch (props.tone) {
    case 'success':
      return 'lucide:check-circle-2'
    case 'warning':
      return 'lucide:alert-triangle'
    case 'error':
      return 'lucide:alert-octagon'
    default:
      return 'lucide:info'
  }
})
</script>

<template>
  <Teleport to="body">
    <AnimatePresence>
      <motion.div
        v-if="message"
        key="toast-banner"
        :role="tone === 'error' ? 'alert' : 'status'"
        :aria-live="tone === 'error' ? 'assertive' : 'polite'"
        :initial="{ opacity: 0, y: 20 }"
        :animate="{ opacity: 1, y: 0 }"
        :exit="{ opacity: 0, y: 16 }"
        :transition="{ type: 'spring', stiffness: 460, damping: 32 }"
        class="fixed bottom-[max(1rem,env(safe-area-inset-bottom))] inset-x-4 sm:start-auto z-[60] sm:w-96 bg-neutral-900 text-white rounded-xl ring-1 ring-white/10 shadow-overlay ps-3.5 pe-2 py-2.5 text-xs font-medium flex items-center justify-between gap-3"
      >
        <div class="flex items-center gap-2.5 min-w-0">
          <Icon
            :icon="iconName"
            class="text-base shrink-0"
            :class="iconClasses"
            aria-hidden="true"
          />
          <span class="break-words leading-relaxed">{{ message }}</span>
        </div>
        <button
          type="button"
          aria-label="Dismiss notification"
          class="size-7 flex items-center justify-center rounded-md text-neutral-400 hover:text-white hover:bg-white/10 transition-colors cursor-pointer shrink-0"
          @click="emit('dismiss')"
        >
          <Icon icon="lucide:x" class="text-xs" aria-hidden="true" />
        </button>
      </motion.div>
    </AnimatePresence>
  </Teleport>
</template>
