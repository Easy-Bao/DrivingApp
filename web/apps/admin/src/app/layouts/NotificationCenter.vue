<script setup lang="ts">
import { computed, ref, useId, watch } from 'vue'
import { onClickOutside } from '@vueuse/core'
import { useRoute } from 'vue-router'
import { Icon } from '@iconify/vue'
import {
  useAttentionQueue,
  type AttentionItem,
  type AttentionTone,
} from '@/app/navigation/use-attention-queue'
import { hasConsoleAccess, useAuthSession } from '@/core'
import { useEscapeKey } from '@/shared'

type PriorityFilter = 'all' | 'urgent'

const route = useRoute()
const authSession = useAuthSession()
const { queue, loading, refreshAll } = useAttentionQueue()

const panelId = useId()
const headingId = useId()
const isOpen = ref(false)
const refreshing = ref(false)
const priorityFilter = ref<PriorityFilter>('all')
const expandedCategories = ref<Record<string, boolean>>({})
const expandedEntries = ref<Record<string, boolean>>({})
const rootRef = ref<HTMLDivElement | null>(null)
const triggerRef = ref<HTMLButtonElement | null>(null)

const pendingItems = computed<AttentionItem[]>(() => {
  if (!hasConsoleAccess(authSession.value.role)) return []
  return queue.value.filter((item) => item.count > 0)
})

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

const totalPending = computed(() => pendingItems.value.reduce((sum, item) => sum + item.count, 0))
const urgentTotal = computed(() => urgentItems.value.reduce((sum, item) => sum + item.count, 0))
const hasUrgent = computed(() => pendingItems.value.some((item) => item.tone === 'danger'))
const badgeLabel = computed(() => (totalPending.value > 99 ? '99+' : String(totalPending.value)))

const triggerLabel = computed(() =>
  totalPending.value > 0
    ? `Notifications, ${totalPending.value} items need attention`
    : 'Notifications, all caught up',
)

const allVisibleExpanded = computed(
  () =>
    visibleItems.value.length > 0 &&
    visibleItems.value.every((item) => Boolean(expandedCategories.value[item.navId])),
)

const toneIconClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-50 text-rose-600 ring-rose-600/15',
  warning: 'bg-amber-50 text-amber-700 ring-amber-600/15',
  neutral: 'bg-neutral-100 text-neutral-600 ring-neutral-500/10',
}

const toneCountClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-600 text-white',
  warning: 'bg-amber-100 text-amber-900',
  neutral: 'bg-neutral-100 text-neutral-700',
}

const toneRailClasses: Record<AttentionTone, string> = {
  danger: 'border-rose-200',
  warning: 'border-amber-200',
  neutral: 'border-neutral-200',
}

const toneDotClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-500',
  warning: 'bg-amber-500',
  neutral: 'bg-neutral-400',
}

const toneMiniBadgeClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-50 text-rose-700 ring-rose-600/15',
  warning: 'bg-amber-50 text-amber-800 ring-amber-600/15',
  neutral: 'bg-neutral-100 text-neutral-600 ring-neutral-500/10',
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
  const key = entryKey(navId, entryId)
  expandedEntries.value = {
    ...expandedEntries.value,
    [key]: !expandedEntries.value[key],
  }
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
  if (!mixed && priorityFilter.value !== 'all') priorityFilter.value = 'all'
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
      <span
        v-if="totalPending > 0"
        data-test="notification-count"
        class="absolute top-1 right-1 min-w-4 h-4 px-1 flex items-center justify-center rounded-full text-[9px] font-semibold leading-none tabular-nums text-white ring-2 ring-white"
        :class="hasUrgent ? 'bg-rose-600' : 'bg-neutral-900'"
      >
        {{ badgeLabel }}
      </span>
    </button>

    <Transition name="popover">
      <div
        v-if="isOpen"
        :id="panelId"
        role="dialog"
        :aria-labelledby="headingId"
        class="absolute right-0 top-full mt-2 z-50 w-[min(27rem,calc(100vw-1.5rem))] origin-top-right rounded-xl bg-white shadow-raised ring-1 ring-neutral-950/8 overflow-hidden"
      >
        <div class="px-4 pt-3.5 pb-2.5 border-b border-neutral-100 space-y-2.5">
          <div class="flex items-center justify-between gap-2">
            <div class="flex items-center gap-2 min-w-0">
              <h2 :id="headingId" class="text-[13px] font-semibold text-neutral-900 truncate">
                Notifications
              </h2>
              <span
                v-if="totalPending > 0"
                class="px-1.5 py-0.5 rounded-full text-[10px] font-semibold tabular-nums"
                :class="hasUrgent ? 'bg-rose-50 text-rose-700' : 'bg-neutral-100 text-neutral-700'"
              >
                {{ totalPending }} open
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
            v-if="hasMixedPriority"
            role="group"
            aria-label="Filter notifications by priority"
            class="inline-flex items-center gap-1 p-0.5 rounded-lg bg-neutral-100 ring-1 ring-inset ring-neutral-200/70"
          >
            <button
              type="button"
              data-test="notification-filter-all"
              :aria-pressed="priorityFilter === 'all'"
              class="px-2.5 h-6 rounded-md text-[11px] font-semibold transition-colors cursor-pointer tabular-nums"
              :class="
                priorityFilter === 'all'
                  ? 'bg-white text-neutral-900 shadow-xs ring-1 ring-neutral-950/5'
                  : 'text-neutral-500 hover:text-neutral-900'
              "
              @click="priorityFilter = 'all'"
            >
              All ({{ totalPending }})
            </button>
            <button
              type="button"
              data-test="notification-filter-urgent"
              :aria-pressed="priorityFilter === 'urgent'"
              class="px-2.5 h-6 rounded-md text-[11px] font-semibold transition-colors cursor-pointer tabular-nums"
              :class="
                priorityFilter === 'urgent'
                  ? 'bg-white text-rose-700 shadow-xs ring-1 ring-neutral-950/5'
                  : 'text-neutral-500 hover:text-neutral-900'
              "
              @click="priorityFilter = 'urgent'"
            >
              Urgent ({{ urgentTotal }})
            </button>
          </div>
        </div>

        <ul
          v-if="visibleItems.length > 0"
          class="max-h-[min(31rem,calc(100dvh-7rem))] overflow-y-auto overscroll-contain p-1.5 space-y-1"
        >
          <li
            v-for="item in visibleItems"
            :key="item.navId"
            data-test="notification-category"
            :data-nav-id="item.navId"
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
                class="flex-1 min-w-0 flex items-center gap-2.5 px-2.5 py-2 text-left rounded-lg cursor-pointer"
                @click="toggleCategory(item.navId)"
              >
                <span
                  class="size-8 shrink-0 flex items-center justify-center rounded-lg ring-1 ring-inset"
                  :class="toneIconClasses[item.tone]"
                >
                  <Icon :icon="item.icon" class="text-[15px]" aria-hidden="true" />
                </span>
                <span class="flex-1 min-w-0">
                  <span class="block text-[13px] font-medium text-neutral-900 truncate">
                    {{ item.label }}
                  </span>
                  <span
                    v-if="!isCategoryOpen(item.navId) && item.entries[0]"
                    class="block text-[11px] text-neutral-500 truncate mt-0.5"
                  >
                    {{ item.entries[0].title }}
                  </span>
                </span>
                <span
                  class="min-w-6 h-5 px-1.5 flex items-center justify-center rounded-full text-[11px] font-semibold tabular-nums shrink-0"
                  :class="toneCountClasses[item.tone]"
                >
                  {{ item.count }}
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
                class="size-7 mr-1.5 shrink-0 flex items-center justify-center rounded-md text-neutral-400 hover:text-neutral-900 hover:bg-neutral-100 transition-colors"
                @click="closePanel()"
              >
                <Icon icon="lucide:arrow-up-right" class="text-xs" aria-hidden="true" />
              </RouterLink>
            </div>

            <Transition name="subdropdown">
              <div
                v-if="isCategoryOpen(item.navId)"
                :id="categoryPanelId(item.navId)"
                data-test="notification-category-panel"
                class="ml-5 pl-2.5 pr-1 pt-1 pb-1.5 border-l-2 space-y-1"
                :class="toneRailClasses[item.tone]"
              >
                <div
                  v-for="entry in item.entries"
                  :key="entry.id"
                  data-test="notification-entry"
                  class="rounded-lg"
                >
                  <button
                    type="button"
                    data-test="notification-entry-trigger"
                    :aria-expanded="isEntryOpen(item.navId, entry.id)"
                    :aria-controls="entryPanelId(item.navId, entry.id)"
                    class="w-full flex items-start gap-2 rounded-lg px-2 py-1.5 text-left transition-colors cursor-pointer"
                    :class="
                      isEntryOpen(item.navId, entry.id)
                        ? 'bg-neutral-100/80'
                        : 'hover:bg-neutral-50'
                    "
                    @click="toggleEntry(item.navId, entry.id)"
                  >
                    <span
                      class="size-1.5 rounded-full mt-1.5 shrink-0"
                      :class="toneDotClasses[entry.badgeTone ?? item.tone]"
                      aria-hidden="true"
                    />
                    <span class="flex-1 min-w-0">
                      <span class="flex items-center justify-between gap-2">
                        <span class="text-xs font-semibold text-neutral-900 truncate">
                          {{ entry.title }}
                        </span>
                        <span
                          v-if="entry.badge"
                          class="px-1.5 py-0.5 rounded-md text-[10px] font-semibold ring-1 ring-inset shrink-0 tabular-nums"
                          :class="toneMiniBadgeClasses[entry.badgeTone ?? item.tone]"
                        >
                          {{ entry.badge }}
                        </span>
                      </span>
                      <span class="block text-[11px] text-neutral-500 truncate mt-0.5">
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
                        isEntryOpen(item.navId, entry.id) ? 'rotate-180 text-neutral-700' : ''
                      "
                      aria-hidden="true"
                    />
                  </button>

                  <Transition name="subdropdown">
                    <div
                      v-if="isEntryOpen(item.navId, entry.id)"
                      :id="entryPanelId(item.navId, entry.id)"
                      data-test="notification-entry-panel"
                      class="ml-3 pl-2.5 pt-1 pb-1 border-l border-neutral-200"
                    >
                      <div
                        class="rounded-lg bg-neutral-50 border border-neutral-200/80 p-2.5 space-y-2"
                      >
                        <dl class="grid grid-cols-2 gap-x-3 gap-y-1.5 text-[11px]">
                          <div v-for="detail in entry.details" :key="detail.label" class="min-w-0">
                            <dt class="text-[10px] text-neutral-500">{{ detail.label }}</dt>
                            <dd
                              class="text-neutral-900 font-medium truncate"
                              :class="detail.mono ? 'font-mono' : ''"
                              :title="detail.value"
                            >
                              {{ detail.value }}
                            </dd>
                          </div>
                        </dl>

                        <p
                          v-if="entry.note"
                          class="text-[11px] text-neutral-700 leading-relaxed bg-white border border-neutral-200/70 rounded-md px-2 py-1.5 line-clamp-3"
                        >
                          {{ entry.note }}
                        </p>

                        <div
                          class="pt-1.5 border-t border-neutral-200/70 flex flex-wrap items-center gap-1.5"
                        >
                          <RouterLink
                            :to="entry.primaryAction.to"
                            data-test="notification-entry-primary-action"
                            class="inline-flex items-center gap-1 px-2.5 py-1 rounded-md bg-neutral-900 hover:bg-neutral-800 text-white text-[11px] font-semibold transition-colors"
                            @click="closePanel()"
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
                            class="inline-flex items-center gap-1 px-2 py-1 rounded-md border border-neutral-300 bg-white hover:bg-neutral-100 text-neutral-700 text-[11px] font-medium transition-colors"
                            @click="closePanel()"
                          >
                            {{ entry.secondaryAction.label }}
                          </RouterLink>
                        </div>
                      </div>
                    </div>
                  </Transition>
                </div>

                <div class="pt-0.5 px-2">
                  <RouterLink
                    :to="item.path"
                    data-test="notification-category-view-all"
                    class="inline-flex items-center gap-1 text-[11px] font-semibold text-neutral-600 hover:text-neutral-950 transition-colors"
                    @click="closePanel()"
                  >
                    <span>
                      {{
                        item.count > item.entries.length
                          ? `View all ${item.count} in ${item.shortLabel}`
                          : `Open ${item.shortLabel}`
                      }}
                    </span>
                    <Icon icon="lucide:arrow-right" class="text-[11px]" aria-hidden="true" />
                  </RouterLink>
                </div>
              </div>
            </Transition>
          </li>
        </ul>

        <div v-else class="px-4 pb-6 pt-5 flex flex-col items-center text-center gap-2">
          <span
            class="size-10 flex items-center justify-center rounded-full bg-emerald-50 text-emerald-600 ring-4 ring-emerald-50/50"
          >
            <Icon icon="lucide:check" class="text-base" aria-hidden="true" />
          </span>
          <p class="text-[13px] font-medium text-neutral-800">All caught up</p>
          <p class="text-xs text-neutral-500">No queues need attention right now.</p>
        </div>
      </div>
    </Transition>
  </div>
</template>
