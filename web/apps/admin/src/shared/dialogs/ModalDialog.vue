<script lang="ts">
let openModalCount = 0
let savedBodyOverflow: string | null = null

function lockBodyScroll() {
  if (typeof document === 'undefined') return
  if (openModalCount === 0) {
    savedBodyOverflow = document.body.style.overflow
    document.body.style.overflow = 'hidden'
  }
  openModalCount += 1
}

function unlockBodyScroll() {
  if (typeof document === 'undefined' || openModalCount === 0) return
  openModalCount -= 1
  if (openModalCount === 0) {
    document.body.style.overflow = savedBodyOverflow ?? ''
    savedBodyOverflow = null
  }
}
</script>

<script setup lang="ts">
import {
  computed,
  nextTick,
  onBeforeUnmount,
  ref,
  useId,
  watch,
  type ComponentPublicInstance,
} from 'vue'
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'
import { useEscapeKey } from '@/shared/composables/use-escape-key'

export type ModalSize = 'sm' | 'md' | 'lg' | 'xl' | '2xl'

const FOCUSABLE_SELECTOR = [
  'a[href]',
  'button:not([disabled])',
  'input:not([disabled])',
  'select:not([disabled])',
  'textarea:not([disabled])',
  '[tabindex]:not([tabindex="-1"])',
].join(', ')

const props = withDefaults(
  defineProps<{
    open: boolean
    title: string
    subtitle?: string
    size?: ModalSize
    closeOnBackdrop?: boolean
    dismissible?: boolean
    closeLabel?: string
  }>(),
  {
    subtitle: undefined,
    size: 'lg',
    closeOnBackdrop: true,
    dismissible: true,
    closeLabel: 'Close dialog',
  },
)

const emit = defineEmits<{
  (e: 'update:open', value: boolean): void
  (e: 'close'): void
}>()

const headingId = useId()
const dialogPanelRef = ref<HTMLDivElement | ComponentPublicInstance | null>(null)
let isScrollLocked = false
let previousFocusedElement: HTMLElement | null = null

function getDialogPanelElement(): HTMLDivElement | null {
  const target = dialogPanelRef.value
  if (!target) return null
  if (target instanceof HTMLDivElement) return target
  const el = target.$el
  return el instanceof HTMLDivElement ? el : null
}

const sizeClass = computed(() => {
  switch (props.size) {
    case 'sm':
      return 'max-w-sm'
    case 'md':
      return 'max-w-md'
    case 'xl':
      return 'max-w-xl'
    case '2xl':
      return 'max-w-2xl'
    default:
      return 'max-w-lg'
  }
})

function closeDialog() {
  if (!props.dismissible) return
  emit('update:open', false)
  emit('close')
}

function handleBackdropClick() {
  if (props.closeOnBackdrop && props.dismissible) {
    closeDialog()
  }
}

function trapFocus(event: KeyboardEvent) {
  const panel = getDialogPanelElement()
  if (!panel) return

  const focusableElements = Array.from(panel.querySelectorAll<HTMLElement>(FOCUSABLE_SELECTOR))
  if (focusableElements.length === 0) {
    event.preventDefault()
    panel.focus()
    return
  }

  const first = focusableElements[0]!
  const last = focusableElements[focusableElements.length - 1]!
  const active = document.activeElement

  if (event.shiftKey) {
    if (active === first || active === panel || !panel.contains(active)) {
      event.preventDefault()
      last.focus()
    }
  } else if (active === last) {
    event.preventDefault()
    first.focus()
  }
}

function releaseDialogFocusAndScroll() {
  if (isScrollLocked) {
    unlockBodyScroll()
    isScrollLocked = false
  }
  if (previousFocusedElement?.isConnected) {
    previousFocusedElement.focus()
  }
  previousFocusedElement = null
}

watch(
  () => props.open,
  async (isOpen) => {
    if (isOpen) {
      if (typeof document !== 'undefined' && document.activeElement instanceof HTMLElement) {
        previousFocusedElement = document.activeElement
      }
      if (!isScrollLocked) {
        lockBodyScroll()
        isScrollLocked = true
      }
      await nextTick()
      getDialogPanelElement()?.focus()
    } else {
      releaseDialogFocusAndScroll()
    }
  },
  { immediate: true },
)

onBeforeUnmount(() => {
  releaseDialogFocusAndScroll()
})

useEscapeKey(() => props.open && props.dismissible, closeDialog)
</script>

<template>
  <Teleport to="body">
    <AnimatePresence>
      <motion.div
        v-if="open"
        key="modal-backdrop"
        role="dialog"
        aria-modal="true"
        :aria-labelledby="headingId"
        :initial="{ opacity: 0 }"
        :animate="{ opacity: 1 }"
        :exit="{ opacity: 0 }"
        :transition="{ duration: 0.18, ease: [0.23, 1, 0.32, 1] }"
        class="dialog-backdrop fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-neutral-950/60 p-3 sm:p-4 pb-[max(0.75rem,env(safe-area-inset-bottom))]"
        @click.self="handleBackdropClick"
      >
        <motion.div
          ref="dialogPanelRef"
          tabindex="-1"
          :class="sizeClass"
          :initial="{ opacity: 0, y: 10, scale: 0.97 }"
          :animate="{ opacity: 1, y: 0, scale: 1 }"
          :exit="{ opacity: 0, scale: 0.98 }"
          :transition="{ type: 'spring', stiffness: 480, damping: 36, mass: 0.75 }"
          class="dialog-panel w-full bg-white rounded-2xl ring-1 ring-neutral-950/5 shadow-overlay flex flex-col max-h-[90dvh] overflow-hidden focus:outline-none"
          @keydown.tab="trapFocus"
        >
          <div class="px-5 pt-5 pb-4 shrink-0">
            <div class="flex items-start justify-between gap-3">
              <div class="flex-1 min-w-0">
                <h2
                  :id="headingId"
                  class="text-[15px] font-semibold tracking-tight text-neutral-900 text-balance wrap-anywhere"
                >
                  {{ title }}
                </h2>
              </div>
              <div class="flex items-center gap-2 shrink-0 -mt-1 -me-1.5">
                <slot name="header-meta" />
                <button
                  type="button"
                  :disabled="!dismissible"
                  :aria-label="closeLabel"
                  class="size-8 rounded-lg flex items-center justify-center text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 disabled:opacity-40 disabled:cursor-not-allowed transition-colors cursor-pointer"
                  @click="closeDialog"
                >
                  <Icon icon="lucide:x" class="text-base" aria-hidden="true" />
                </button>
              </div>
            </div>
            <div v-if="$slots.subtitle" class="mt-1.5">
              <slot name="subtitle" />
            </div>
            <p v-else-if="subtitle" class="mt-1 text-xs text-neutral-500 wrap-anywhere">
              {{ subtitle }}
            </p>
          </div>

          <div class="px-5 pb-5 overflow-y-auto flex-1 min-h-0">
            <slot />
          </div>

          <div
            v-if="$slots.footer"
            class="px-5 py-3.5 border-t border-neutral-100 bg-neutral-50/70 flex flex-wrap items-center justify-end gap-2 shrink-0"
          >
            <slot name="footer" />
          </div>
        </motion.div>
      </motion.div>
    </AnimatePresence>
  </Teleport>
</template>
