<script setup lang="ts" generic="T extends string = string">
import { computed, nextTick, ref, useId } from 'vue'
import { onClickOutside, useEventListener } from '@vueuse/core'
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'

type RawOption<V extends string> = V | { label: string; value: V; disabled?: boolean }

interface NormalizedOption<V extends string> {
  label: string
  value: V
  disabled: boolean
}

const props = withDefaults(
  defineProps<{
    modelValue: T
    options: readonly RawOption<T>[]
    ariaLabel?: string
    ariaLabelledby?: string
    ariaDescribedby?: string
    placeholder?: string
    fullWidth?: boolean
    disabled?: boolean
  }>(),
  {
    ariaLabel: undefined,
    ariaLabelledby: undefined,
    ariaDescribedby: undefined,
    placeholder: 'Select...',
    fullWidth: false,
    disabled: false,
  },
)

const emit = defineEmits<{
  (e: 'update:modelValue', value: T): void
}>()

const listboxId = useId()

const getOptionId = (index: number) => `${listboxId}-option-${index}`

const normalizedOptions = computed<NormalizedOption<T>[]>(() =>
  props.options.map((option) =>
    typeof option === 'string'
      ? { label: option, value: option, disabled: false }
      : { label: option.label, value: option.value, disabled: Boolean(option.disabled) },
  ),
)

const selectedLabel = computed(() => {
  const match = normalizedOptions.value.find((option) => option.value === props.modelValue)
  return match ? match.label : props.placeholder
})

const triggerRef = ref<HTMLButtonElement | null>(null)
const menuRef = ref<HTMLDivElement | null>(null)
const isOpen = ref(false)
const activeIndex = ref(-1)
const menuStyle = ref<Record<string, string>>({
  top: '0px',
  left: '0px',
  minWidth: '180px',
})

const activeDescendantId = computed(() => {
  if (!isOpen.value || activeIndex.value < 0) return undefined
  return getOptionId(activeIndex.value)
})

const updatePosition = () => {
  const trigger = triggerRef.value
  if (!trigger) return
  const rect = trigger.getBoundingClientRect()
  const viewportHeight = typeof window !== 'undefined' ? window.innerHeight : 800
  const viewportWidth = typeof window !== 'undefined' ? window.innerWidth : 1280
  const estimatedHeight = Math.min(normalizedOptions.value.length * 32 + 4, 260)
  const spaceBelow = viewportHeight - rect.bottom
  const openUpward = spaceBelow < estimatedHeight && rect.top > estimatedHeight

  const width = Math.max(rect.width, 168)
  const maxLeft = Math.max(8, viewportWidth - width - 8)
  const left = Math.min(Math.max(8, rect.left), maxLeft)

  if (openUpward) {
    menuStyle.value = {
      bottom: `${Math.max(8, viewportHeight - rect.top + 4)}px`,
      left: `${left}px`,
      minWidth: `${width}px`,
      transformOrigin: 'bottom left',
    }
  } else {
    menuStyle.value = {
      top: `${rect.bottom + 4}px`,
      left: `${left}px`,
      minWidth: `${width}px`,
      transformOrigin: 'top left',
    }
  }
}

const openMenu = async () => {
  if (props.disabled) return
  isOpen.value = true
  const currentIndex = normalizedOptions.value.findIndex(
    (option) => option.value === props.modelValue,
  )
  activeIndex.value = currentIndex >= 0 ? currentIndex : 0
  await nextTick()
  updatePosition()
}

const closeMenu = (restoreFocus = false) => {
  if (!isOpen.value) return
  isOpen.value = false
  activeIndex.value = -1
  if (restoreFocus) {
    triggerRef.value?.focus()
  }
}

const toggleMenu = () => {
  if (props.disabled) return
  if (isOpen.value) {
    closeMenu(true)
  } else {
    void openMenu()
  }
}

const selectOption = (option: NormalizedOption<T>) => {
  if (option.disabled) return
  emit('update:modelValue', option.value)
  closeMenu(true)
}

const moveActive = (delta: number) => {
  const items = normalizedOptions.value
  if (items.length === 0) return
  let index = activeIndex.value
  for (let step = 0; step < items.length; step++) {
    index = (index + delta + items.length) % items.length
    if (!items[index]?.disabled) {
      activeIndex.value = index
      return
    }
  }
}

const moveActiveToBoundary = (boundary: 'first' | 'last') => {
  const items = normalizedOptions.value
  if (items.length === 0) return
  if (boundary === 'first') {
    const firstEnabledIndex = items.findIndex((option) => !option.disabled)
    if (firstEnabledIndex >= 0) activeIndex.value = firstEnabledIndex
    return
  }
  for (let index = items.length - 1; index >= 0; index -= 1) {
    if (!items[index]?.disabled) {
      activeIndex.value = index
      return
    }
  }
}

const onDocumentKeydown = (event: KeyboardEvent) => {
  if (!isOpen.value) return
  if (event.key === 'Escape') {
    event.preventDefault()
    event.stopPropagation()
    closeMenu(true)
  } else if (event.key === 'ArrowDown') {
    event.preventDefault()
    moveActive(1)
  } else if (event.key === 'ArrowUp') {
    event.preventDefault()
    moveActive(-1)
  } else if (event.key === 'Home') {
    event.preventDefault()
    moveActiveToBoundary('first')
  } else if (event.key === 'End') {
    event.preventDefault()
    moveActiveToBoundary('last')
  } else if (event.key === 'Tab') {
    closeMenu(false)
  } else if (event.key === 'Enter' || event.key === ' ') {
    const active = normalizedOptions.value[activeIndex.value]
    if (active && !active.disabled) {
      event.preventDefault()
      selectOption(active)
    }
  }
}

const openWindow = () => (isOpen.value ? window : null)
const openDocument = () => (isOpen.value ? document : null)

onClickOutside(menuRef, () => closeMenu(false), { ignore: [triggerRef] })
useEventListener(openDocument, 'keydown', onDocumentKeydown)
useEventListener(openWindow, 'resize', updatePosition, { passive: true })
useEventListener(openWindow, 'scroll', updatePosition, { capture: true, passive: true })

const onTriggerKeydown = (event: KeyboardEvent) => {
  if (props.disabled) return
  if (!isOpen.value && (event.key === 'ArrowDown' || event.key === 'ArrowUp')) {
    event.preventDefault()
    void openMenu()
  }
}
</script>

<template>
  <button
    ref="triggerRef"
    type="button"
    role="combobox"
    :disabled="disabled"
    :aria-expanded="isOpen"
    :aria-controls="isOpen ? listboxId : undefined"
    :aria-activedescendant="activeDescendantId"
    aria-haspopup="listbox"
    :aria-label="ariaLabelledby ? undefined : (ariaLabel ?? 'Select option')"
    :aria-labelledby="ariaLabelledby"
    :aria-describedby="ariaDescribedby"
    :class="[
      fullWidth ? 'w-full' : 'w-full sm:w-auto',
      disabled
        ? 'bg-neutral-100 text-neutral-500 cursor-not-allowed'
        : 'bg-white text-neutral-900 hover:border-neutral-300 cursor-pointer',
    ]"
    class="inline-flex items-center justify-between gap-3 h-8 px-3 border border-neutral-200 rounded-lg shadow-xs text-xs font-medium focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 transition-colors"
    @click="toggleMenu"
    @keydown="onTriggerKeydown"
  >
    <span class="truncate text-start">{{ selectedLabel }}</span>
    <Icon
      icon="lucide:chevron-down"
      class="h-3.5 w-3.5 shrink-0 text-neutral-500 transition-transform duration-200 ease-out"
      :class="isOpen ? 'rotate-180 text-neutral-900' : ''"
      aria-hidden="true"
    />
  </button>

  <Teleport to="body">
    <AnimatePresence>
      <motion.div
        v-if="isOpen"
        :id="listboxId"
        key="select-listbox"
        ref="menuRef"
        role="listbox"
        :aria-label="ariaLabelledby ? undefined : ariaLabel"
        :aria-labelledby="ariaLabelledby || undefined"
        :style="menuStyle"
        :initial="{ opacity: 0, scale: 0.97, y: -4 }"
        :animate="{ opacity: 1, scale: 1, y: 0 }"
        :exit="{ opacity: 0, scale: 0.97, y: -2 }"
        :transition="{ duration: 0.14, ease: [0.23, 1, 0.32, 1] }"
        class="fixed z-[100] bg-white rounded-xl ring-1 ring-neutral-950/8 shadow-raised p-1 max-h-64 overflow-y-auto"
      >
        <button
          v-for="(option, index) in normalizedOptions"
          :id="getOptionId(index)"
          :key="option.value"
          type="button"
          role="option"
          :aria-selected="option.value === modelValue"
          :disabled="option.disabled"
          class="w-full text-start px-2.5 py-1.5 rounded-md text-xs flex items-center justify-between gap-2"
          :class="
            option.disabled
              ? 'text-neutral-400 cursor-not-allowed'
              : activeIndex === index
                ? 'bg-neutral-100 text-neutral-900 cursor-pointer'
                : 'text-neutral-700 cursor-pointer'
          "
          @mouseenter="activeIndex = index"
          @click="selectOption(option)"
        >
          <span class="truncate" :class="option.value === modelValue ? 'text-neutral-950' : ''">
            {{ option.label }}
          </span>
          <Icon
            v-if="option.value === modelValue"
            icon="lucide:check"
            class="h-3.5 w-3.5 shrink-0 text-neutral-900"
            aria-hidden="true"
          />
        </button>
      </motion.div>
    </AnimatePresence>
  </Teleport>
</template>
