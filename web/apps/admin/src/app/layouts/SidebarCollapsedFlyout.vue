<script setup lang="ts">
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'

export interface FlyoutItem {
  id: string
  label: string
  icon: string
  badge?: string | number
  isActive?: boolean
  onSelect: () => void
}

export interface FlyoutState {
  id: string
  title: string
  activeItemLabel?: string | null
  metaText?: string
  items: FlyoutItem[]
  top: number
  left: number
}

export interface TooltipState {
  label: string
  top: number
  left: number
}

defineProps<{
  collapsed: boolean
  activeFlyout: FlyoutState | null
  collapsedTooltip: TooltipState | null
}>()

const emit = defineEmits<{
  (e: 'cancelClose'): void
  (e: 'scheduleClose'): void
}>()
</script>

<template>
  <Teleport to="body">
    <AnimatePresence>
      <motion.div
        v-if="collapsed && activeFlyout"
        :key="activeFlyout.id"
        data-test="collapsed-flyout"
        role="menu"
        :aria-label="activeFlyout.title"
        :initial="{ opacity: 0, x: -6, scale: 0.97 }"
        :animate="{ opacity: 1, x: 0, scale: 1 }"
        :exit="{ opacity: 0, x: -4, scale: 0.98 }"
        :transition="{ duration: 0.14, ease: [0.23, 1, 0.32, 1] }"
        class="fixed z-50 w-56 bg-white rounded-xl ring-1 ring-neutral-950/8 shadow-raised overflow-hidden"
        :style="{ top: `${activeFlyout.top}px`, left: `${activeFlyout.left}px` }"
        @mouseenter="emit('cancelClose')"
        @mouseleave="emit('scheduleClose')"
      >
        <div
          class="px-3 pt-2.5 pb-1.5 flex items-center justify-between gap-2 text-xs font-semibold text-neutral-900"
        >
          <span class="truncate">{{ activeFlyout.title }}</span>
          <span
            v-if="activeFlyout.activeItemLabel"
            class="text-[10px] font-medium text-neutral-500 truncate max-w-[110px]"
          >
            {{ activeFlyout.activeItemLabel }}
          </span>
          <span v-else class="text-[10px] font-medium tabular-nums text-neutral-500">
            {{ activeFlyout.metaText ?? activeFlyout.items.length }}
          </span>
        </div>
        <div class="p-1 pt-0 space-y-0.5 max-h-72 overflow-y-auto">
          <button
            v-for="item in activeFlyout.items"
            :key="item.id"
            type="button"
            role="menuitem"
            :aria-current="item.isActive ? 'page' : undefined"
            class="w-full h-8 px-2.5 rounded-md text-start text-xs font-medium flex items-center justify-between gap-2 transition-colors cursor-pointer"
            :class="
              item.isActive
                ? 'bg-neutral-900 text-white'
                : 'text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900'
            "
            @click="item.onSelect()"
          >
            <span class="flex items-center gap-2 min-w-0">
              <Icon
                :icon="item.icon"
                class="text-sm shrink-0"
                :class="item.isActive ? 'text-white' : 'text-neutral-400'"
                aria-hidden="true"
              />
              <span class="truncate">{{ item.label }}</span>
            </span>
            <span
              v-if="item.badge"
              class="min-w-5 h-5 px-1.5 flex items-center justify-center rounded-full text-[10px] font-semibold tabular-nums shrink-0"
              :class="
                item.isActive ? 'bg-white text-neutral-900' : 'bg-neutral-100 text-neutral-600'
              "
            >
              {{ item.badge }}
            </span>
          </button>
        </div>
      </motion.div>
    </AnimatePresence>

    <AnimatePresence>
      <motion.div
        v-if="collapsed && collapsedTooltip && !activeFlyout"
        :key="collapsedTooltip.label"
        data-test="collapsed-tooltip"
        role="tooltip"
        :initial="{ opacity: 0, x: -4 }"
        :animate="{ opacity: 1, x: 0 }"
        :exit="{ opacity: 0, x: -2 }"
        :transition="{ duration: 0.12, ease: [0.23, 1, 0.32, 1] }"
        class="fixed z-50 -translate-y-1/2 bg-neutral-900 text-white rounded-md px-2 py-1 text-[11px] font-medium pointer-events-none shadow-raised"
        :style="{ top: `${collapsedTooltip.top}px`, left: `${collapsedTooltip.left}px` }"
      >
        {{ collapsedTooltip.label }}
      </motion.div>
    </AnimatePresence>
  </Teleport>
</template>
