<script setup lang="ts">
import { computed, onBeforeUnmount, watch } from 'vue'
import { Icon } from '@iconify/vue'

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

let dismissTimer: ReturnType<typeof setTimeout> | null = null

const clearDismissTimer = () => {
  if (dismissTimer !== null) {
    clearTimeout(dismissTimer)
    dismissTimer = null
  }
}

watch(
  [() => props.message, () => props.duration],
  ([message, duration]) => {
    clearDismissTimer()
    if (!message || duration <= 0) return
    dismissTimer = setTimeout(() => {
      dismissTimer = null
      emit('dismiss')
    }, duration)
  },
  { immediate: true },
)

onBeforeUnmount(clearDismissTimer)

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
    <Transition name="toast">
      <div
        v-if="message"
        :role="tone === 'error' ? 'alert' : 'status'"
        :aria-live="tone === 'error' ? 'assertive' : 'polite'"
        class="fixed bottom-4 right-4 left-4 sm:left-auto z-[60] sm:w-96 bg-neutral-900 text-white rounded-xl ring-1 ring-white/10 shadow-overlay pl-3.5 pr-2 py-2.5 text-xs font-medium flex items-center justify-between gap-3"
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
      </div>
    </Transition>
  </Teleport>
</template>
