<script setup lang="ts">
import { AnimatePresence, motion } from 'motion-v'
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import NavRouteLine from '@/shared/components/NavRouteLine.vue'

const LABEL = 'Partner With Us'
const EASE = [0.22, 1, 0.36, 1] as const

const route = useRoute()
const root = ref<HTMLElement | null>(null)
const trigger = ref<HTMLButtonElement | null>(null)
const isOpen = ref(false)
const isCurrent = computed(() => route?.path === '/drive')

function close() {
  isOpen.value = false
}

function handleKeyDown(event: KeyboardEvent) {
  if (event.key !== 'Escape' || !isOpen.value) return
  close()
  trigger.value?.focus()
}

function handlePointerDown(event: PointerEvent) {
  if (event.target instanceof Node && !root.value?.contains(event.target)) close()
}

function handleFocusOut(event: FocusEvent) {
  const next = event.relatedTarget
  if (next instanceof Node && !root.value?.contains(next)) close()
}

watch(() => route?.fullPath, close)

onMounted(() => {
  window.addEventListener('keydown', handleKeyDown)
  window.addEventListener('pointerdown', handlePointerDown)
})

onBeforeUnmount(() => {
  window.removeEventListener('keydown', handleKeyDown)
  window.removeEventListener('pointerdown', handlePointerDown)
})
</script>

<template>
  <div ref="root" class="relative" @focusout="handleFocusOut">
    <button
      ref="trigger"
      type="button"
      aria-controls="partner-menu"
      :aria-expanded="isOpen"
      :aria-current="isCurrent ? 'true' : undefined"
      class="group flex items-center gap-1.5 rounded-sm text-[0.9375rem] transition-colors duration-150"
      :class="
        isCurrent
          ? 'font-bold text-neutral-950'
          : isOpen
            ? 'text-neutral-950'
            : 'text-neutral-500 hover:text-neutral-950'
      "
      @click="isOpen = !isOpen"
    >
      <span class="relative py-3">
        <span class="block">{{ LABEL }}</span>
        <span class="invisible block h-0 overflow-hidden font-bold" aria-hidden="true">
          {{ LABEL }}
        </span>
        <NavRouteLine v-if="isCurrent" />
      </span>
      <svg
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        stroke-width="2.2"
        stroke-linecap="round"
        stroke-linejoin="round"
        class="size-4 transition-transform duration-200 motion-reduce:transition-none"
        :class="{ 'rotate-180': isOpen }"
        aria-hidden="true"
      >
        <path d="m6 9 6 6 6-6" />
      </svg>
    </button>

    <AnimatePresence>
      <motion.div
        v-if="isOpen"
        id="partner-menu"
        :initial="{ opacity: 0, y: -6, scale: 0.98 }"
        :animate="{ opacity: 1, y: 0, scale: 1 }"
        :exit="{ opacity: 0, y: -4, transition: { duration: 0.12 } }"
        :transition="{ duration: 0.2, ease: EASE }"
        class="absolute top-full -left-4 mt-2 w-[22rem] origin-top-left rounded-2xl border border-neutral-200 bg-white p-2 shadow-[0_20px_44px_-16px_rgba(9,13,22,0.22)]"
      >
        <RouterLink
          to="/drive"
          class="flex items-center gap-4 rounded-xl p-2.5 transition-colors duration-150 hover:bg-neutral-100"
          @click="close"
        >
          <span class="grid size-18 shrink-0 place-items-center rounded-lg bg-neutral-100">
            <AppIllustration name="tricycle" class="w-14" />
          </span>
          <span>
            <span class="block text-base font-bold text-neutral-950">RideCo Drivers</span>
            <span class="mt-0.5 block text-sm leading-5 text-neutral-500">
              Earn with your Bao Bao or tricycle
            </span>
          </span>
        </RouterLink>
      </motion.div>
    </AnimatePresence>
  </div>
</template>
