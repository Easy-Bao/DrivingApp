<script setup lang="ts">
import { computed, ref, useId, watch } from 'vue'
import { onClickOutside } from '@vueuse/core'
import { useRoute } from 'vue-router'
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'
import {
  useAttentionQueue,
  type AttentionItem,
  type AttentionTone,
} from '@/app/navigation/use-attention-queue'
import { useNotificationState } from '@/app/navigation/use-notification-state'
import { hasConsoleAccess, useAuthSession } from '@/core'
import { useEscapeKey } from '@/shared'

type PriorityFilter = 'all' | 'urgent'

interface SwipeDragInfo {
  offset: { x: number; y: number }
  velocity: { x: number; y: number }
}

const SWIPE_DELETE_OFFSET_PX = -72
const SWIPE_DELETE_VELOCITY_PX = -320

const route = useRoute()
const authSession = useAuthSession()
const { queue, loading, refreshAll } = useAttentionQueue()
const {
  isEntryRead,
  visibleEntriesForItem,
  dismissedCountForItem,
  effectiveCountForItem,
  unreadCountForItem,
  markEntryRead,
  toggleEntryRead,
  dismissEntry,
  restoreDismissed,
  markAllRead,
  markAllUnread,
} = useNotificationState()

const panelId = useId()
const headingId = useId()
const filterIndicatorId = `notification-filter-${useId()}`
const isOpen = ref(false)
const refreshing = ref(false)
const priorityFilter = ref<PriorityFilter>('all')
const filterDirection = ref<1 | -1>(1)
const expandedCategories = ref<Record<string, boolean>>({})
const expandedEntries = ref<Record<string, boolean>>({})
const rootRef = ref<HTMLDivElement | null>(null)
const triggerRef = ref<HTMLButtonElement | null>(null)
let suppressNextEntryClickUntil = 0

const rawPendingItems = computed<AttentionItem[]>(() => {
  if (!hasConsoleAccess(authSession.value.role)) return []
  return queue.value.filter((item) => item.count > 0)
})

const pendingItems = computed<AttentionItem[]>(() =>
  rawPendingItems.value.filter((item) => effectiveCountForItem(item) > 0),
)

const urgentItems = computed(() =>
  pendingItems.value.filter((item) => item.tone === 'danger' || item.tone === 'warning'),
)

const hasMixedPriority = computed(
  () => urgentItems.value.length > 0 && urgentItems.value.length < pendingItems.value.length,
)

const visibleItems = computed(() => {
  if (priorityFilter.value === 'urgent' && hasMixedPriority.value) {
    return urgentItems.value
  }
  return pendingItems.value
})

const totalPending = computed(() =>
  pendingItems.value.reduce((sum, item) => sum + effectiveCountForItem(item), 0),
)
const urgentTotal = computed(() =>
  urgentItems.value.reduce((sum, item) => sum + effectiveCountForItem(item), 0),
)
const totalUnread = computed(() =>
  pendingItems.value.reduce((sum, item) => sum + unreadCountForItem(item), 0),
)
const visibleUnread = computed(() =>
  visibleItems.value.reduce((sum, item) => sum + unreadCountForItem(item), 0),
)
const visibleTotal = computed(() =>
  visibleItems.value.reduce((sum, item) => sum + effectiveCountForItem(item), 0),
)
const hasUnreadVisible = computed(() => visibleUnread.value > 0)
const hasReadVisible = computed(() => visibleTotal.value > visibleUnread.value)

const dismissedActiveCount = computed(() =>
  rawPendingItems.value.reduce((sum, item) => sum + dismissedCountForItem(item), 0),
)

const hasUrgentUnread = computed(() =>
  pendingItems.value.some((item) => item.tone === 'danger' && unreadCountForItem(item) > 0),
)
const badgeLabel = computed(() => (totalUnread.value > 99 ? '99+' : String(totalUnread.value)))

const triggerLabel = computed(() => {
  if (totalUnread.value > 0) {
    return `Notifications, ${totalUnread.value} unread items need attention`
  }
  if (totalPending.value > 0) {
    return `Notifications, ${totalPending.value} items open, all read`
  }
  return 'Notifications, all caught up'
})

const allVisibleExpanded = computed(
  () =>
    visibleItems.value.length > 0 &&
    visibleItems.value.every((item) => Boolean(expandedCategories.value[item.navId])),
)

const toneIconClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-50 text-rose-600',
  warning: 'bg-amber-50 text-amber-700',
  neutral: 'bg-neutral-100 text-neutral-600',
}

const toneCountClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-600 text-white',
  warning: 'bg-amber-100 text-amber-900',
  neutral: 'bg-neutral-100 text-neutral-700',
}

const toneDotClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-600',
  warning: 'bg-amber-500',
  neutral: 'bg-neutral-900',
}

const toneMiniBadgeClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-50 text-rose-700',
  warning: 'bg-amber-50 text-amber-800',
  neutral: 'bg-neutral-100 text-neutral-600',
}

function entryKey(navId: string, entryId: string): string {
  return `${navId}:${entryId}`
}

function categoryPanelId(navId: string): string {
  return `${panelId}-cat-${navId}`
}

function entryPanelId(navId: string, entryId: string): string {
  return `${panelId}-entry-${navId}-${entryId}`
}

function isCategoryOpen(navId: string): boolean {
  return Boolean(expandedCategories.value[navId])
}

function isEntryOpen(navId: string, entryId: string): boolean {
  return Boolean(expandedEntries.value[entryKey(navId, entryId)])
}

function setPriorityFilter(next: PriorityFilter): void {
  if (priorityFilter.value === next) return
  filterDirection.value = next === 'urgent' ? 1 : -1
  priorityFilter.value = next
}

function toggleCategory(navId: string): void {
  const next = !expandedCategories.value[navId]
  expandedCategories.value = { ...expandedCategories.value, [navId]: next }
  if (!next) {
    const prefix = `${navId}:`
    const nextEntries: Record<string, boolean> = {}
    for (const [key, open] of Object.entries(expandedEntries.value)) {
      if (!key.startsWith(prefix) && open) nextEntries[key] = true
    }
    expandedEntries.value = nextEntries
  }
}

function toggleEntry(navId: string, entryId: string): void {
  if (Date.now() < suppressNextEntryClickUntil) return
  const key = entryKey(navId, entryId)
  const nextOpen = !expandedEntries.value[key]
  expandedEntries.value = {
    ...expandedEntries.value,
    [key]: nextOpen,
  }
  if (nextOpen) {
    markEntryRead(navId, entryId)
  }
}

function handleEntryDragStart(): void {
  suppressNextEntryClickUntil = Date.now() + 260
}

function handleEntryDragEnd(navId: string, entryId: string, info: SwipeDragInfo): void {
  suppressNextEntryClickUntil = Date.now() + 180
  if (info.offset.x <= SWIPE_DELETE_OFFSET_PX || info.velocity.x <= SWIPE_DELETE_VELOCITY_PX) {
    handleDismissEntry(navId, entryId)
  }
}

function handleDismissEntry(navId: string, entryId: string): void {
  const key = entryKey(navId, entryId)
  if (expandedEntries.value[key]) {
    const next = { ...expandedEntries.value }
    delete next[key]
    expandedEntries.value = next
  }
  dismissEntry(navId, entryId)
}

function toggleAllCategories(): void {
  const next = !allVisibleExpanded.value
  const updated: Record<string, boolean> = {}
  for (const item of visibleItems.value) {
    updated[item.navId] = next
  }
  expandedCategories.value = updated
  if (!next) expandedEntries.value = {}
}

function seedDefaultExpanded(): void {
  const next: Record<string, boolean> = {}
  if (visibleItems.value.length === 1) {
    next[visibleItems.value[0]!.navId] = true
  } else {
    for (const item of visibleItems.value) {
      if (item.tone === 'danger') next[item.navId] = true
    }
  }
  expandedCategories.value = next
  expandedEntries.value = {}
}

function closePanel(restoreFocus = false): void {
  if (!isOpen.value) return
  isOpen.value = false
  expandedEntries.value = {}
  if (restoreFocus) triggerRef.value?.focus()
}

function togglePanel(): void {
  if (isOpen.value) {
    closePanel()
    return
  }
  seedDefaultExpanded()
  isOpen.value = true
}

async function handleRefresh(): Promise<void> {
  if (refreshing.value) return
  refreshing.value = true
  try {
    await refreshAll()
  } finally {
    refreshing.value = false
  }
}

onClickOutside(rootRef, () => closePanel())
useEscapeKey(isOpen, () => closePanel(true))

watch(
  () => route.path,
  () => closePanel(),
)

watch(hasMixedPriority, (mixed) => {
  if (!mixed && priorityFilter.value !== 'all') {
    filterDirection.value = -1
    priorityFilter.value = 'all'
  }
})
</script>

<template>
  <div ref="rootRef" class="relative">
    <button
      ref="triggerRef"
      type="button"
      data-test="notification-trigger"
      class="relative size-9 flex items-center justify-center rounded-lg transition-colors cursor-pointer"
      :class="
        isOpen
          ? 'bg-neutral-100 text-neutral-900'
          : 'text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900'
      "
      :aria-label="triggerLabel"
      :aria-expanded="isOpen"
      :aria-controls="isOpen ? panelId : undefined"
      aria-haspopup="dialog"
      @click="togglePanel"
    >
      <Icon icon="lucide:bell" class="text-[17px]" aria-hidden="true" />
      <AnimatePresence>
        <motion.span
          v-if="totalUnread > 0"
          key="notification-badge"
          data-test="notification-count"
          :initial="{ opacity: 0, scale: 0.6 }"
          :animate="{ opacity: 1, scale: 1 }"
          :exit="{ opacity: 0, scale: 0.6 }"
          :transition="{ type: 'spring', stiffness: 520, damping: 28 }"
          class="absolute top-0.5 start-1/2 min-w-4 h-4 px-1 flex items-center justify-center rounded-full text-[9px] font-semibold leading-none tabular-nums text-white ring-2 ring-white"
          :class="hasUrgentUnread ? 'bg-rose-600' : 'bg-neutral-900'"
        >
          {{ badgeLabel }}
        </motion.span>
      </AnimatePresence>
    </button>

    <AnimatePresence>
      <motion.div
        v-if="isOpen"
        :id="panelId"
        key="notification-panel"
        role="dialog"
        :aria-labelledby="headingId"
        :initial="{ opacity: 0, scale: 0.96, y: -6 }"
        :animate="{ opacity: 1, scale: 1, y: 0 }"
        :exit="{ opacity: 0, scale: 0.97, y: -4 }"
        :transition="{ type: 'spring', stiffness: 520, damping: 36, mass: 0.7 }"
        class="absolute end-0 top-full mt-2 z-50 w-[min(27rem,calc(100vw-2rem))] origin-top-right rtl:origin-top-left rounded-xl bg-white shadow-raised ring-1 ring-neutral-950/8 overflow-hidden"
      >
        <div class="px-4 pt-3.5 pb-2.5 border-b border-neutral-100 space-y-2.5">
          <div class="flex items-center justify-between gap-2">
            <div class="flex items-center gap-2 min-w-0">
              <h2 :id="headingId" class="text-[13px] font-semibold text-neutral-900 truncate">
                Notifications
              </h2>
              <span
                v-if="totalUnread > 0"
                class="px-1.5 py-0.5 rounded-full text-[10px] font-semibold tabular-nums"
                :class="
                  hasUrgentUnread ? 'bg-rose-50 text-rose-700' : 'bg-neutral-100 text-neutral-700'
                "
              >
                {{ totalUnread }} unread
              </span>
              <span
                v-else-if="totalPending > 0"
                class="px-1.5 py-0.5 rounded-full text-[10px] font-medium bg-neutral-100 text-neutral-500"
              >
                All read
              </span>
            </div>

            <div class="flex items-center gap-1 shrink-0">
              <button
                v-if="visibleItems.length > 0"
                type="button"
                data-test="notification-toggle-all"
                class="px-2 py-1 rounded-md text-[11px] font-medium text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer"
                @click="toggleAllCategories"
              >
                {{ allVisibleExpanded ? 'Collapse all' : 'Expand all' }}
              </button>
              <button
                type="button"
                data-test="notification-refresh"
                class="size-7 flex items-center justify-center rounded-md text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer disabled:opacity-50"
                :disabled="refreshing"
                aria-label="Refresh notifications"
                title="Refresh notifications"
                @click="handleRefresh"
              >
                <Icon
                  icon="lucide:refresh-cw"
                  class="text-xs"
                  :class="refreshing || loading ? 'animate-spin' : ''"
                  aria-hidden="true"
                />
              </button>
            </div>
          </div>

          <div
            v-if="hasMixedPriority || visibleItems.length > 0"
            class="flex flex-wrap items-center justify-between gap-2"
          >
            <div
              v-if="hasMixedPriority"
              role="group"
              aria-label="Filter notifications by priority"
              class="inline-flex items-center gap-0.5 p-0.5 rounded-lg bg-neutral-100"
            >
              <button
                type="button"
                data-test="notification-filter-all"
                :aria-pressed="priorityFilter === 'all'"
                class="relative px-2.5 h-6 rounded-md text-[11px] font-semibold transition-colors cursor-pointer tabular-nums"
                :class="
                  priorityFilter === 'all'
                    ? 'text-neutral-900'
                    : 'text-neutral-500 hover:text-neutral-900'
                "
                @click="setPriorityFilter('all')"
              >
                <motion.span
                  v-if="priorityFilter === 'all'"
                  :layout-id="filterIndicatorId"
                  class="absolute inset-0 rounded-md bg-white shadow-xs"
                  :transition="{ type: 'spring', stiffness: 460, damping: 34 }"
                />
                <span class="relative z-10">All ({{ totalPending }})</span>
              </button>
              <button
                type="button"
                data-test="notification-filter-urgent"
                :aria-pressed="priorityFilter === 'urgent'"
                class="relative px-2.5 h-6 rounded-md text-[11px] font-semibold transition-colors cursor-pointer tabular-nums"
                :class="
                  priorityFilter === 'urgent'
                    ? 'text-rose-700'
                    : 'text-neutral-500 hover:text-neutral-900'
                "
                @click="setPriorityFilter('urgent')"
              >
                <motion.span
                  v-if="priorityFilter === 'urgent'"
                  :layout-id="filterIndicatorId"
                  class="absolute inset-0 rounded-md bg-white shadow-xs"
                  :transition="{ type: 'spring', stiffness: 460, damping: 34 }"
                />
                <span class="relative z-10">Urgent ({{ urgentTotal }})</span>
              </button>
            </div>

            <div
              v-if="visibleItems.length > 0"
              class="flex items-center gap-1 ms-auto"
              role="group"
              aria-label="Notification read actions"
            >
              <button
                v-if="hasUnreadVisible"
                type="button"
                data-test="notification-mark-all-read"
                class="px-2 py-1 rounded-md text-[11px] font-medium text-neutral-600 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer"
                @click="markAllRead(visibleItems)"
              >
                Mark all read
              </button>
              <button
                v-if="hasReadVisible"
                type="button"
                data-test="notification-mark-all-unread"
                class="px-2 py-1 rounded-md text-[11px] font-medium text-neutral-600 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer"
                @click="markAllUnread(visibleItems)"
              >
                Mark all unread
              </button>
            </div>
          </div>
        </div>

        <div
          class="max-h-[min(31rem,calc(100dvh-7rem))] overflow-y-auto overflow-x-hidden overscroll-contain"
        >
          <AnimatePresence mode="wait">
            <motion.ul
              v-if="visibleItems.length > 0"
              :key="priorityFilter"
              :initial="{ opacity: 0, x: filterDirection * 18 }"
              :animate="{ opacity: 1, x: 0 }"
              :exit="{ opacity: 0, x: filterDirection * -18 }"
              :transition="{ duration: 0.18, ease: [0.23, 1, 0.32, 1] }"
              class="p-1.5 space-y-1"
            >
              <AnimatePresence>
                <motion.li
                  v-for="item in visibleItems"
                  :key="item.navId"
                  layout="position"
                  data-test="notification-category"
                  :data-nav-id="item.navId"
                  :initial="{ opacity: 0, y: -4 }"
                  :animate="{ opacity: 1, y: 0 }"
                  :exit="{ opacity: 0, height: 0, overflow: 'hidden' }"
                  :transition="{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }"
                  class="rounded-lg"
                >
                  <div
                    class="flex items-center gap-1 rounded-lg transition-colors"
                    :class="isCategoryOpen(item.navId) ? 'bg-neutral-50/90' : 'hover:bg-neutral-50'"
                  >
                    <button
                      type="button"
                      data-test="notification-category-trigger"
                      :aria-expanded="isCategoryOpen(item.navId)"
                      :aria-controls="categoryPanelId(item.navId)"
                      class="flex-1 min-w-0 flex items-center gap-2.5 px-2.5 py-2 text-start rounded-lg cursor-pointer"
                      @click="toggleCategory(item.navId)"
                    >
                      <span
                        class="size-8 shrink-0 flex items-center justify-center rounded-lg"
                        :class="toneIconClasses[item.tone]"
                      >
                        <Icon :icon="item.icon" class="text-[15px]" aria-hidden="true" />
                      </span>
                      <span class="flex-1 min-w-0">
                        <span
                          class="block text-[13px] truncate"
                          :class="
                            unreadCountForItem(item) > 0
                              ? 'font-medium text-neutral-900'
                              : 'font-normal text-neutral-600'
                          "
                        >
                          {{ item.label }}
                        </span>
                        <span
                          v-if="!isCategoryOpen(item.navId) && visibleEntriesForItem(item)[0]"
                          class="block text-[11px] text-neutral-500 truncate mt-0.5"
                        >
                          {{ visibleEntriesForItem(item)[0]!.title }}
                        </span>
                      </span>
                      <span
                        class="min-w-6 h-5 px-1.5 flex items-center justify-center rounded-full text-[11px] font-semibold tabular-nums shrink-0"
                        :class="
                          unreadCountForItem(item) > 0
                            ? toneCountClasses[item.tone]
                            : 'bg-neutral-100 text-neutral-500'
                        "
                      >
                        {{ effectiveCountForItem(item) }}
                      </span>
                      <Icon
                        icon="lucide:chevron-down"
                        class="text-xs text-neutral-400 shrink-0 transition-transform duration-150"
                        :class="isCategoryOpen(item.navId) ? 'rotate-180 text-neutral-700' : ''"
                        aria-hidden="true"
                      />
                    </button>

                    <RouterLink
                      :to="item.path"
                      :aria-label="`Open ${item.label}`"
                      :title="`Open ${item.shortLabel}`"
                      class="size-7 me-1.5 shrink-0 flex items-center justify-center rounded-md text-neutral-400 hover:text-neutral-900 hover:bg-neutral-100 transition-colors"
                      @click="closePanel()"
                    >
                      <Icon icon="lucide:arrow-up-right" class="text-xs" aria-hidden="true" />
                    </RouterLink>
                  </div>

                  <AnimatePresence>
                    <motion.div
                      v-if="isCategoryOpen(item.navId)"
                      :id="categoryPanelId(item.navId)"
                      key="category-panel"
                      data-test="notification-category-panel"
                      :initial="{ opacity: 0, height: 0 }"
                      :animate="{ opacity: 1, height: 'auto' }"
                      :exit="{ opacity: 0, height: 0 }"
                      :transition="{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }"
                      class="overflow-hidden"
                    >
                      <div class="ms-4 ps-2 pe-1 pt-1 pb-1.5 space-y-1">
                        <AnimatePresence>
                          <motion.div
                            v-for="entry in visibleEntriesForItem(item)"
                            :key="entry.id"
                            layout="position"
                            data-test="notification-entry"
                            :data-entry-id="entry.id"
                            :data-read="isEntryRead(item, entry.id) ? 'true' : 'false'"
                            :initial="{ opacity: 0, y: -4 }"
                            :animate="{ opacity: 1, y: 0 }"
                            :exit="{ opacity: 0, x: -72, height: 0 }"
                            :transition="{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }"
                            class="relative overflow-hidden rounded-lg"
                          >
                            <div
                              aria-hidden="true"
                              class="absolute inset-0 flex items-center justify-end gap-1.5 pe-3 rounded-lg bg-rose-600 text-white text-[11px] font-semibold pointer-events-none"
                            >
                              <Icon icon="lucide:trash-2" class="text-xs" />
                              <span>Delete</span>
                            </div>

                            <motion.div
                              data-test="notification-entry-swipe"
                              drag="x"
                              :drag-constraints="{ left: -120, right: 0 }"
                              :drag-elastic="{ left: 0.2, right: 0.05 }"
                              :drag-snap-to-origin="true"
                              :drag-direction-lock="true"
                              :on-drag-start="handleEntryDragStart"
                              :on-drag-end="
                                (
                                  _event: MouseEvent | TouchEvent | PointerEvent,
                                  info: SwipeDragInfo,
                                ) => handleEntryDragEnd(item.navId, entry.id, info)
                              "
                              class="relative rounded-lg bg-white touch-pan-y"
                            >
                              <div
                                class="group flex items-start gap-1 rounded-lg transition-colors"
                                :class="
                                  isEntryOpen(item.navId, entry.id)
                                    ? 'bg-neutral-100/80'
                                    : 'hover:bg-neutral-50'
                                "
                              >
                                <button
                                  type="button"
                                  data-test="notification-entry-trigger"
                                  :aria-expanded="isEntryOpen(item.navId, entry.id)"
                                  :aria-controls="entryPanelId(item.navId, entry.id)"
                                  class="flex-1 min-w-0 flex items-start gap-2 rounded-lg px-2 py-1.5 text-start cursor-pointer"
                                  @click="toggleEntry(item.navId, entry.id)"
                                >
                                  <span
                                    v-if="!isEntryRead(item, entry.id)"
                                    data-test="notification-unread-dot"
                                    aria-hidden="true"
                                    class="size-1.5 rounded-full shrink-0 mt-1.5"
                                    :class="toneDotClasses[entry.badgeTone ?? item.tone]"
                                  />
                                  <span class="flex-1 min-w-0">
                                    <span class="flex items-center justify-between gap-2">
                                      <span
                                        class="text-xs truncate"
                                        :class="
                                          isEntryRead(item, entry.id)
                                            ? 'font-normal text-neutral-600'
                                            : 'font-semibold text-neutral-900'
                                        "
                                      >
                                        {{ entry.title }}
                                      </span>
                                      <span
                                        v-if="entry.badge"
                                        class="px-1.5 py-0.5 rounded-md text-[10px] font-semibold shrink-0 tabular-nums"
                                        :class="toneMiniBadgeClasses[entry.badgeTone ?? item.tone]"
                                      >
                                        {{ entry.badge }}
                                      </span>
                                    </span>
                                    <span
                                      class="block text-[11px] text-neutral-500 truncate mt-0.5"
                                    >
                                      {{ entry.subtitle }}
                                    </span>
                                    <span
                                      v-if="entry.timestamp"
                                      class="block text-[10px] text-neutral-400 mt-0.5"
                                    >
                                      {{ entry.timestamp }}
                                    </span>
                                  </span>
                                  <Icon
                                    icon="lucide:chevron-down"
                                    class="text-[11px] text-neutral-400 mt-1 shrink-0 transition-transform duration-150"
                                    :class="
                                      isEntryOpen(item.navId, entry.id)
                                        ? 'rotate-180 text-neutral-700'
                                        : ''
                                    "
                                    aria-hidden="true"
                                  />
                                </button>

                                <div
                                  class="flex items-center gap-0.5 pt-1 pe-1 shrink-0 opacity-70 group-hover:opacity-100 focus-within:opacity-100 transition-opacity"
                                >
                                  <button
                                    type="button"
                                    data-test="notification-entry-read-toggle"
                                    :aria-label="
                                      isEntryRead(item, entry.id)
                                        ? `Mark ${entry.title} as unread`
                                        : `Mark ${entry.title} as read`
                                    "
                                    :title="
                                      isEntryRead(item, entry.id)
                                        ? 'Mark as unread'
                                        : 'Mark as read'
                                    "
                                    class="size-6 flex items-center justify-center rounded-md text-neutral-400 hover:text-neutral-900 hover:bg-neutral-200/70 transition-colors cursor-pointer"
                                    @click.stop="toggleEntryRead(item, entry.id)"
                                  >
                                    <Icon
                                      :icon="
                                        isEntryRead(item, entry.id)
                                          ? 'lucide:mail'
                                          : 'lucide:mail-open'
                                      "
                                      class="text-xs"
                                      aria-hidden="true"
                                    />
                                  </button>
                                  <button
                                    type="button"
                                    data-test="notification-entry-dismiss"
                                    :aria-label="`Delete ${entry.title} notification`"
                                    title="Delete notification"
                                    class="size-6 flex items-center justify-center rounded-md text-neutral-400 hover:text-rose-700 hover:bg-rose-50 transition-colors cursor-pointer"
                                    @click.stop="handleDismissEntry(item.navId, entry.id)"
                                  >
                                    <Icon
                                      icon="lucide:trash-2"
                                      class="text-xs"
                                      aria-hidden="true"
                                    />
                                  </button>
                                </div>
                              </div>

                              <AnimatePresence>
                                <motion.div
                                  v-if="isEntryOpen(item.navId, entry.id)"
                                  :id="entryPanelId(item.navId, entry.id)"
                                  key="entry-panel"
                                  data-test="notification-entry-panel"
                                  :initial="{ opacity: 0, height: 0 }"
                                  :animate="{ opacity: 1, height: 'auto' }"
                                  :exit="{ opacity: 0, height: 0 }"
                                  :transition="{ duration: 0.18, ease: [0.23, 1, 0.32, 1] }"
                                  class="overflow-hidden"
                                >
                                  <div class="ms-2 pt-1 pb-1">
                                    <div class="rounded-lg bg-neutral-50 p-2.5 space-y-2">
                                      <dl class="grid grid-cols-2 gap-x-3 gap-y-1.5 text-[11px]">
                                        <div
                                          v-for="detail in entry.details"
                                          :key="detail.label"
                                          class="min-w-0"
                                        >
                                          <dt class="text-[10px] text-neutral-500">
                                            {{ detail.label }}
                                          </dt>
                                          <dd
                                            class="text-neutral-900 font-medium truncate tabular-nums"
                                            :class="detail.mono ? 'font-mono' : ''"
                                            :title="detail.value"
                                          >
                                            {{ detail.value }}
                                          </dd>
                                        </div>
                                      </dl>

                                      <p
                                        v-if="entry.note"
                                        class="text-[11px] text-neutral-700 leading-relaxed bg-white rounded-md px-2 py-1.5 line-clamp-3"
                                      >
                                        {{ entry.note }}
                                      </p>

                                      <div class="pt-1 flex flex-wrap items-center gap-1.5">
                                        <RouterLink
                                          :to="entry.primaryAction.to"
                                          data-test="notification-entry-primary-action"
                                          class="inline-flex items-center gap-1 px-2.5 py-1 rounded-md bg-neutral-900 hover:bg-neutral-800 text-white text-[11px] font-semibold transition-colors"
                                          @click="
                                            () => {
                                              markEntryRead(item.navId, entry.id)
                                              closePanel()
                                            }
                                          "
                                        >
                                          <span>{{ entry.primaryAction.label }}</span>
                                          <Icon
                                            icon="lucide:arrow-right"
                                            class="text-[11px]"
                                            aria-hidden="true"
                                          />
                                        </RouterLink>
                                        <RouterLink
                                          v-if="entry.secondaryAction"
                                          :to="entry.secondaryAction.to"
                                          data-test="notification-entry-secondary-action"
                                          class="inline-flex items-center gap-1 px-2 py-1 rounded-md border border-neutral-200 bg-white hover:bg-neutral-100 text-neutral-700 text-[11px] font-medium transition-colors"
                                          @click="
                                            () => {
                                              markEntryRead(item.navId, entry.id)
                                              closePanel()
                                            }
                                          "
                                        >
                                          {{ entry.secondaryAction.label }}
                                        </RouterLink>
                                      </div>
                                    </div>
                                  </div>
                                </motion.div>
                              </AnimatePresence>
                            </motion.div>
                          </motion.div>
                        </AnimatePresence>

                        <div class="pt-0.5 px-2">
                          <RouterLink
                            :to="item.path"
                            data-test="notification-category-view-all"
                            class="inline-flex min-h-6 items-center gap-1 text-[11px] font-semibold text-neutral-600 hover:text-neutral-950 transition-colors"
                            @click="closePanel()"
                          >
                            <span>
                              {{
                                effectiveCountForItem(item) > visibleEntriesForItem(item).length
                                  ? `View all ${effectiveCountForItem(item)} in ${item.shortLabel}`
                                  : `Open ${item.shortLabel}`
                              }}
                            </span>
                            <Icon
                              icon="lucide:arrow-right"
                              class="text-[11px]"
                              aria-hidden="true"
                            />
                          </RouterLink>
                        </div>
                      </div>
                    </motion.div>
                  </AnimatePresence>
                </motion.li>
              </AnimatePresence>
            </motion.ul>

            <motion.div
              v-else
              key="empty-notifications"
              :initial="{ opacity: 0 }"
              :animate="{ opacity: 1 }"
              :exit="{ opacity: 0 }"
              :transition="{ duration: 0.16 }"
              class="px-4 py-8 text-center space-y-2"
            >
              <p class="text-[13px] font-medium text-neutral-800">All caught up</p>
              <p class="text-xs text-neutral-500">
                {{
                  dismissedActiveCount > 0
                    ? 'All active notifications were deleted from this view.'
                    : 'No queues need attention right now.'
                }}
              </p>
              <button
                v-if="dismissedActiveCount > 0"
                type="button"
                data-test="notification-restore-dismissed"
                class="mt-1 px-2.5 py-1 rounded-md border border-neutral-200 bg-white hover:bg-neutral-50 text-[11px] font-medium text-neutral-700 transition-colors cursor-pointer"
                @click="restoreDismissed"
              >
                Restore {{ dismissedActiveCount }} deleted
              </button>
            </motion.div>
          </AnimatePresence>
        </div>

        <div
          v-if="visibleItems.length > 0 && dismissedActiveCount > 0"
          class="px-3.5 py-2 border-t border-neutral-100 bg-neutral-50/70 flex items-center justify-between gap-2 text-[11px]"
        >
          <span class="text-neutral-500 tabular-nums">
            {{ dismissedActiveCount }} deleted from view
          </span>
          <button
            type="button"
            data-test="notification-restore-dismissed"
            class="font-medium text-neutral-700 hover:text-neutral-950 transition-colors cursor-pointer"
            @click="restoreDismissed"
          >
            Restore all
          </button>
        </div>
      </motion.div>
    </AnimatePresence>
  </div>
</template>
