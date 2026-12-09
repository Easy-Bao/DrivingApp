<script setup lang="ts">
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'
import SidebarCollapsedFlyout, {
  type FlyoutState,
  type TooltipState,
} from '@/app/layouts/SidebarCollapsedFlyout.vue'
import {
  navigationGroups,
  navigationSections,
  pinnedNavItems,
  type NavGroup,
  type NavItem,
  type NavSectionId,
} from '@/app/navigation/menu'
import { useNavigationBadges } from '@/app/navigation/use-navigation-badges'
import { ROLE_PROFILES, canRoleAccessPath, lockAuthSession, useAuthSession } from '@/core'
import { ConfirmDialog, getInitials, useEscapeKey } from '@/shared'

const props = withDefaults(
  defineProps<{
    mobileOpen?: boolean
  }>(),
  {
    mobileOpen: false,
  },
)

const emit = defineEmits<{
  (e: 'closeMobile'): void
}>()

const route = useRoute()
const router = useRouter()

const isCollapsed = ref(false)
const effectivelyCollapsed = computed(() => isCollapsed.value && !props.mobileOpen)
const isToggleHovered = ref(false)
const searchQuery = ref('')
const showSignOutConfirm = ref(false)
const authSession = useAuthSession()
const { dynamicBadges } = useNavigationBadges()

const activeFlyout = ref<FlyoutState | null>(null)
const collapsedTooltip = ref<TooltipState | null>(null)
let flyoutCloseTimer: ReturnType<typeof setTimeout> | null = null

const clearFlyoutTimer = () => {
  if (flyoutCloseTimer !== null) {
    clearTimeout(flyoutCloseTimer)
    flyoutCloseTimer = null
  }
}

useEscapeKey(
  () => Boolean(activeFlyout.value),
  () => {
    activeFlyout.value = null
    collapsedTooltip.value = null
  },
)

onBeforeUnmount(() => {
  clearFlyoutTimer()
})

const openGroupFlyout = (group: NavGroup, event: Event) => {
  if (!effectivelyCollapsed.value) return
  clearFlyoutTimer()
  collapsedTooltip.value = null
  const target = event.currentTarget as HTMLElement | null
  if (!target) return
  const rect = target.getBoundingClientRect()
  const estimatedHeight = 44 + group.items.length * 36
  const maxTop =
    typeof window !== 'undefined'
      ? Math.max(8, window.innerHeight - estimatedHeight - 12)
      : rect.top
  const current = isGroupActive(group) ? activeItem.value : null
  const numericCount = getGroupNotificationCount(group)
  activeFlyout.value = {
    id: group.id,
    title: group.title,
    activeItemLabel: current?.label ?? null,
    metaText: numericCount > 0 ? String(numericCount) : undefined,
    items: group.items.map((item) => ({
      id: item.id,
      label: item.label,
      icon: item.icon,
      badge: item.badge,
      isActive: isItemActive(item),
      onSelect: () => navigateTo(item.path),
    })),
    top: Math.min(rect.top, maxTop),
    left: rect.right + 4,
  }
}

const openProfileFlyout = (event: Event) => {
  if (!effectivelyCollapsed.value) return
  clearFlyoutTimer()
  collapsedTooltip.value = null
  const target = event.currentTarget as HTMLElement | null
  if (!target) return
  const rect = target.getBoundingClientRect()
  const estimatedHeight = 44 + 2 * 36
  const maxTop =
    typeof window !== 'undefined'
      ? Math.max(8, window.innerHeight - estimatedHeight - 12)
      : rect.top
  activeFlyout.value = {
    id: 'profile',
    title: authSession.value.operatorName,
    activeItemLabel: activeRoleLabel.value,
    items: [
      {
        id: 'profile',
        label: 'Profile',
        icon: 'lucide:user',
        isActive: route.path.startsWith('/account/profile'),
        onSelect: () => navigateTo('/account/profile'),
      },
      {
        id: 'lock-session',
        label: 'Lock Session',
        icon: 'lucide:lock',
        isActive: false,
        onSelect: () => {
          activeFlyout.value = null
          showSignOutConfirm.value = true
        },
      },
    ],
    top: Math.min(rect.top, maxTop),
    left: rect.right + 4,
  }
}

const scheduleCloseFlyout = () => {
  clearFlyoutTimer()
  flyoutCloseTimer = setTimeout(() => {
    activeFlyout.value = null
    flyoutCloseTimer = null
  }, 140)
}

const cancelCloseFlyout = () => {
  clearFlyoutTimer()
}

const showButtonTooltip = (label: string, event: Event) => {
  if (!effectivelyCollapsed.value) return
  clearFlyoutTimer()
  activeFlyout.value = null
  const target = event.currentTarget as HTMLElement | null
  if (!target) return
  const rect = target.getBoundingClientRect()
  collapsedTooltip.value = {
    label,
    top: rect.top + rect.height / 2,
    left: rect.right + 8,
  }
}

const hideButtonTooltip = () => {
  collapsedTooltip.value = null
}

const activeRoleLabel = computed(() => {
  const role = authSession.value.role
  return role ? ROLE_PROFILES[role].label : 'Locked'
})

const operatorInitials = computed(() => getInitials(authSession.value.operatorName, 'OP'))

const expandedGroups = ref<Record<string, boolean>>(
  Object.fromEntries(navigationGroups.map((group) => [group.id, Boolean(group.defaultExpanded)])),
)

function toggleCollapse() {
  isCollapsed.value = !isCollapsed.value
  isToggleHovered.value = false
  activeFlyout.value = null
  collapsedTooltip.value = null
}

function toggleGroup(groupId: string) {
  expandedGroups.value[groupId] = !expandedGroups.value[groupId]
}

const allVisibleGroupsExpanded = computed(
  () =>
    visibleGroups.value.length > 0 &&
    visibleGroups.value.every((group) => Boolean(expandedGroups.value[group.id])),
)

function toggleAllGroups() {
  const nextState = !allVisibleGroupsExpanded.value
  for (const group of visibleGroups.value) {
    expandedGroups.value[group.id] = nextState
  }
}

function navigateTo(path: string) {
  activeFlyout.value = null
  collapsedTooltip.value = null
  emit('closeMobile')
  void router.push(path)
}

function confirmSignOut() {
  showSignOutConfirm.value = false
  lockAuthSession()
  emit('closeMobile')
  void router.push({ name: '/auth/login', query: { redirect: route.fullPath } })
}

function enrichItemBadge(item: NavItem): NavItem {
  if (item.id in dynamicBadges.value) {
    return { ...item, badge: dynamicBadges.value[item.id] }
  }
  return item
}

const visiblePinnedItems = computed<NavItem[]>(() => {
  const role = authSession.value.role
  if (!role) return []
  return pinnedNavItems.filter((item) => canRoleAccessPath(role, item.path)).map(enrichItemBadge)
})

const visibleGroups = computed<NavGroup[]>(() => {
  const role = authSession.value.role
  if (!role) return []
  return navigationGroups
    .map((group) => ({
      ...group,
      items: group.items.filter((item) => canRoleAccessPath(role, item.path)).map(enrichItemBadge),
    }))
    .filter((group) => group.items.length > 0)
})

const activeItem = computed(() => {
  const allItems = [...visiblePinnedItems.value, ...visibleGroups.value.flatMap((g) => g.items)]

  const exactMatch = allItems.find((item) => route.path === item.path)
  if (exactMatch) return exactMatch

  if (route.path === '/' || route.path === '/dashboard' || route.path === '/dashboard/overview') {
    return allItems.find((item) => item.id === 'overview')
  }

  const prefixMatches = allItems.filter(
    (item) => item.path !== '/' && route.path.startsWith(`${item.path}/`),
  )
  if (prefixMatches.length > 0) {
    prefixMatches.sort((left, right) => right.path.length - left.path.length)
    return prefixMatches[0]
  }

  return null
})

function isItemActive(item: NavItem): boolean {
  return activeItem.value?.id === item.id && activeItem.value?.path === item.path
}

function isGroupActive(group: NavGroup): boolean {
  return group.items.some((item) => isItemActive(item))
}

function getGroupNotificationCount(group: NavGroup): number {
  return group.items.filter(
    (item) =>
      item.badge !== undefined &&
      (typeof item.badge === 'number' || /^\d+$/.test(item.badge.trim())),
  ).length
}

watch(
  () => [route.path, visibleGroups.value] as const,
  () => {
    for (const group of visibleGroups.value) {
      if (group.items.some((item) => isItemActive(item))) {
        expandedGroups.value[group.id] = true
      }
    }
  },
  { immediate: true },
)

const sectionLabelLookup: Record<NavSectionId, string> = {
  operations: 'operations',
  configuration: 'configuration',
  administration: 'administration',
}

function matchesItemQuery(
  item: NavItem,
  query: string,
  groupTitle = '',
  sectionLabel = '',
): boolean {
  if (item.label.toLowerCase().includes(query)) return true
  if (groupTitle && groupTitle.toLowerCase().includes(query)) return true
  if (sectionLabel && sectionLabel.toLowerCase().includes(query)) return true
  if (item.keywords?.some((keyword) => keyword.toLowerCase().includes(query))) return true
  return false
}

const filteredPinnedItems = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  if (!query) return visiblePinnedItems.value
  return visiblePinnedItems.value.filter((item) => matchesItemQuery(item, query))
})

const filteredSections = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()

  return navigationSections
    .map((section) => {
      const sectionGroups = visibleGroups.value
        .filter((group) => group.section === section.id)
        .map((group) => {
          if (!query) return group
          const matchingItems = group.items.filter((item) =>
            matchesItemQuery(item, query, group.title, sectionLabelLookup[section.id]),
          )
          return {
            ...group,
            items: matchingItems,
          }
        })
        .filter((group) => group.items.length > 0)

      return {
        ...section,
        groups: sectionGroups,
      }
    })
    .filter((section) => section.groups.length > 0)
})

const hasNoSearchMatches = computed(
  () => filteredPinnedItems.value.length === 0 && filteredSections.value.length === 0,
)
</script>

<template>
  <motion.aside
    :animate="{ width: effectivelyCollapsed ? '4.5rem' : '17rem' }"
    :transition="{ duration: 0.25, ease: [0.23, 1, 0.32, 1] }"
    class="bg-white border-r border-neutral-200/80 flex flex-col shrink-0 select-none h-dvh fixed inset-y-0 left-0 lg:sticky lg:top-0 z-40 overflow-hidden transition-transform duration-300 ease-drawer"
    :class="[
      effectivelyCollapsed ? 'w-18' : 'w-68',
      mobileOpen
        ? 'translate-x-0 shadow-overlay lg:shadow-none'
        : '-translate-x-full lg:translate-x-0',
    ]"
    aria-label="Navigation Sidebar"
  >
    <div class="shrink-0">
      <div
        class="h-14 flex items-center"
        :class="effectivelyCollapsed ? 'justify-center px-2' : 'justify-between pl-4 pr-2.5'"
      >
        <div v-if="!effectivelyCollapsed" class="flex items-center gap-2.5 min-w-0">
          <span
            class="size-8 rounded-lg bg-neutral-900 text-white flex items-center justify-center shadow-sm shrink-0"
          >
            <svg
              viewBox="0 0 24 24"
              class="w-[18px] h-[18px]"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
              aria-hidden="true"
            >
              <polygon points="12,2 21,7 21,17 12,22 3,17 3,7" />
              <circle cx="12" cy="12" r="2.5" />
              <line x1="12" y1="2" x2="12" y2="9.5" />
              <line x1="20" y1="16.5" x2="14.2" y2="13.2" />
              <line x1="4" y1="16.5" x2="9.8" y2="13.2" />
            </svg>
          </span>
          <div class="flex flex-col min-w-0 whitespace-nowrap">
            <span class="font-semibold text-sm text-neutral-950 leading-tight">EasyRide</span>
            <span class="text-[11px] text-neutral-500 leading-tight">Admin Console</span>
          </div>
        </div>

        <button
          v-if="mobileOpen"
          type="button"
          class="lg:hidden size-8 flex items-center justify-center text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer shrink-0"
          aria-label="Close navigation menu"
          @click="emit('closeMobile')"
        >
          <Icon icon="lucide:x" class="text-lg" aria-hidden="true" />
        </button>

        <button
          v-else
          type="button"
          class="flex items-center justify-center shrink-0 cursor-pointer transition-colors"
          :class="
            effectivelyCollapsed && !isToggleHovered
              ? 'size-9 rounded-lg bg-neutral-900 text-white shadow-sm'
              : 'size-8 text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100'
          "
          :aria-label="effectivelyCollapsed ? 'Expand sidebar' : 'Collapse sidebar'"
          :title="effectivelyCollapsed ? undefined : 'Collapse sidebar'"
          @mouseenter="((isToggleHovered = true), showButtonTooltip('Expand', $event))"
          @mouseleave="((isToggleHovered = false), hideButtonTooltip())"
          @focus="((isToggleHovered = true), showButtonTooltip('Expand', $event))"
          @blur="((isToggleHovered = false), hideButtonTooltip())"
          @click="toggleCollapse"
        >
          <span
            v-if="effectivelyCollapsed && !isToggleHovered"
            data-test="collapsed-brand-logo"
            class="flex"
          >
            <svg
              viewBox="0 0 24 24"
              class="w-[18px] h-[18px]"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
              aria-hidden="true"
            >
              <polygon points="12,2 21,7 21,17 12,22 3,17 3,7" />
              <circle cx="12" cy="12" r="2.5" />
              <line x1="12" y1="2" x2="12" y2="9.5" />
              <line x1="20" y1="16.5" x2="14.2" y2="13.2" />
              <line x1="4" y1="16.5" x2="9.8" y2="13.2" />
            </svg>
          </span>
          <Icon
            v-else
            data-test="sidebar-toggle-icon"
            :icon="effectivelyCollapsed ? 'lucide:panel-left-open' : 'lucide:panel-left-close'"
            class="text-lg"
            aria-hidden="true"
          />
        </button>
      </div>

      <div v-if="!effectivelyCollapsed" class="px-3 pb-2">
        <div class="flex items-center gap-1.5">
          <div class="relative flex-1 min-w-0">
            <Icon
              icon="lucide:search"
              class="pointer-events-none absolute left-2.5 top-1/2 -translate-y-1/2 text-neutral-400 text-sm"
              aria-hidden="true"
            />
            <input
              v-model="searchQuery"
              type="text"
              aria-label="Filter navigation sections"
              placeholder="Filter menu"
              class="w-full h-8 pl-8 pr-7 bg-neutral-50 border border-neutral-200/80 text-xs placeholder:text-neutral-400 hover:border-neutral-300 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 focus:bg-white transition-colors"
              @keydown.escape="searchQuery = ''"
            />
            <button
              v-if="searchQuery"
              type="button"
              aria-label="Clear navigation filter"
              class="absolute right-1.5 top-1/2 -translate-y-1/2 p-1 rounded-md text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 cursor-pointer"
              @click="searchQuery = ''"
            >
              <Icon icon="lucide:x" class="text-xs" aria-hidden="true" />
            </button>
          </div>
          <button
            v-if="!searchQuery"
            type="button"
            class="size-8 flex items-center justify-center border border-neutral-200/80 bg-neutral-50 text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer shrink-0"
            :aria-label="
              allVisibleGroupsExpanded
                ? 'Collapse all navigation groups'
                : 'Expand all navigation groups'
            "
            :title="allVisibleGroupsExpanded ? 'Collapse all groups' : 'Expand all groups'"
            @click="toggleAllGroups"
          >
            <Icon
              :icon="
                allVisibleGroupsExpanded ? 'lucide:chevrons-down-up' : 'lucide:chevrons-up-down'
              "
              class="text-xs"
              aria-hidden="true"
            />
          </button>
        </div>
      </div>
    </div>

    <nav
      class="flex-1 overflow-y-auto overscroll-contain py-2 space-y-4"
      :class="effectivelyCollapsed ? 'px-2' : 'px-3'"
      aria-label="Main navigation"
    >
      <div
        v-if="hasNoSearchMatches"
        class="px-3 py-6 text-center text-xs text-neutral-500 border border-dashed border-neutral-200 rounded-lg"
      >
        No matching sections for "{{ searchQuery }}"
      </div>

      <div v-if="filteredPinnedItems.length > 0" class="space-y-0.5">
        <template v-for="item in filteredPinnedItems" :key="item.id">
          <button
            v-if="!effectivelyCollapsed"
            type="button"
            :aria-current="isItemActive(item) ? 'page' : undefined"
            class="w-full h-8 flex items-center justify-between gap-2 px-2.5 text-[13px] font-medium transition-colors relative cursor-pointer"
            :class="
              isItemActive(item)
                ? 'text-white'
                : 'text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900'
            "
            @click="navigateTo(item.path)"
          >
            <motion.span
              v-if="isItemActive(item)"
              layoutId="activeSidebarIndicator"
              class="absolute inset-0 rounded-lg bg-neutral-900"
              :transition="{ type: 'spring', duration: 0.35, bounce: 0.15 }"
            />
            <span class="relative z-10 flex items-center gap-2.5 truncate">
              <Icon
                :icon="item.icon"
                class="text-[15px] shrink-0"
                :class="isItemActive(item) ? 'text-white' : 'text-neutral-400'"
                aria-hidden="true"
              />
              <span class="truncate">{{ item.label }}</span>
            </span>
          </button>

          <div v-else class="flex justify-center">
            <button
              type="button"
              :aria-label="item.label"
              :aria-current="isItemActive(item) ? 'page' : undefined"
              class="relative size-10 flex items-center justify-center transition-colors cursor-pointer"
              :class="
                isItemActive(item)
                  ? 'bg-neutral-900 text-white'
                  : 'text-neutral-500 hover:bg-neutral-100 hover:text-neutral-900'
              "
              @mouseenter="showButtonTooltip(item.label, $event)"
              @mouseleave="hideButtonTooltip"
              @focus="showButtonTooltip(item.label, $event)"
              @blur="hideButtonTooltip"
              @click="navigateTo(item.path)"
            >
              <Icon :icon="item.icon" class="text-base shrink-0" aria-hidden="true" />
            </button>
          </div>
        </template>
      </div>

      <div
        v-for="section in filteredSections"
        :key="section.id"
        :data-nav-section="section.id"
        class="space-y-0.5"
        :class="effectivelyCollapsed ? 'pt-3 border-t border-neutral-100' : ''"
      >
        <div
          v-if="!effectivelyCollapsed"
          class="px-2.5 pb-1.5 text-[10px] font-semibold uppercase tracking-[0.08em] text-neutral-400"
        >
          {{ section.label }}
        </div>

        <div v-for="group in section.groups" :key="group.id">
          <button
            v-if="!effectivelyCollapsed"
            type="button"
            :aria-expanded="Boolean(expandedGroups[group.id] || searchQuery)"
            class="w-full h-8 flex items-center justify-between px-2.5 text-[13px] font-medium transition-colors cursor-pointer hover:bg-neutral-100"
            :class="
              isGroupActive(group) ? 'text-neutral-950' : 'text-neutral-600 hover:text-neutral-900'
            "
            @click="toggleGroup(group.id)"
          >
            <span class="flex items-center gap-2.5 min-w-0">
              <Icon
                :icon="group.icon"
                class="text-[15px] shrink-0"
                :class="isGroupActive(group) ? 'text-neutral-700' : 'text-neutral-400'"
                aria-hidden="true"
              />
              <span class="truncate">{{ group.title }}</span>
            </span>
            <span class="flex items-center gap-1.5 shrink-0">
              <span
                v-if="
                  !expandedGroups[group.id] && !searchQuery && getGroupNotificationCount(group) > 0
                "
                data-test="folded-group-notif-count"
                class="min-w-[18px] h-[18px] px-1 flex items-center justify-center rounded-full text-[10px] font-semibold leading-none tabular-nums bg-neutral-900 text-white"
              >
                {{ getGroupNotificationCount(group) }}
              </span>
              <Icon
                icon="lucide:chevron-right"
                class="text-xs text-neutral-400 transition-transform duration-200 ease-out"
                :class="expandedGroups[group.id] || searchQuery ? 'rotate-90' : ''"
                aria-hidden="true"
              />
            </span>
          </button>

          <div v-else class="flex justify-center py-0.5">
            <button
              type="button"
              :aria-label="group.title"
              :aria-expanded="activeFlyout?.id === group.id"
              aria-haspopup="menu"
              class="relative size-10 flex items-center justify-center transition-colors cursor-pointer"
              :class="
                isGroupActive(group)
                  ? 'bg-neutral-900 text-white'
                  : activeFlyout?.id === group.id
                    ? 'bg-neutral-100 text-neutral-900'
                    : 'text-neutral-500 hover:bg-neutral-100 hover:text-neutral-900'
              "
              @mouseenter="openGroupFlyout(group, $event)"
              @mouseleave="scheduleCloseFlyout"
              @focus="openGroupFlyout(group, $event)"
              @blur="scheduleCloseFlyout"
              @click="navigateTo(group.items[0]?.path || '/dashboard/overview')"
            >
              <Icon :icon="group.icon" class="text-base shrink-0" aria-hidden="true" />
              <span
                v-if="getGroupNotificationCount(group) > 0"
                data-test="collapsed-notif-count"
                class="absolute -top-0.5 -right-0.5 min-w-4 h-4 px-1 flex items-center justify-center rounded-full text-[9px] font-semibold leading-none tabular-nums bg-neutral-900 text-white ring-2 ring-white"
              >
                {{ getGroupNotificationCount(group) }}
              </span>
            </button>
          </div>

          <AnimatePresence>
            <motion.div
              v-if="!effectivelyCollapsed && (expandedGroups[group.id] || searchQuery)"
              :initial="{ opacity: 0, height: 0 }"
              :animate="{ opacity: 1, height: 'auto' }"
              :exit="{ opacity: 0, height: 0 }"
              :transition="{ duration: 0.22, ease: [0.77, 0, 0.175, 1] }"
              class="overflow-hidden"
            >
              <div class="ml-[18px] pl-2.5 py-0.5 border-l border-neutral-200/80 space-y-0.5">
                <button
                  v-for="item in group.items"
                  :key="item.id"
                  type="button"
                  :aria-current="isItemActive(item) ? 'page' : undefined"
                  class="w-full h-8 flex items-center justify-between gap-2 px-2.5 text-[13px] transition-colors relative cursor-pointer"
                  :class="
                    isItemActive(item)
                      ? 'text-white font-medium'
                      : 'text-neutral-500 hover:bg-neutral-100 hover:text-neutral-900'
                  "
                  @click="navigateTo(item.path)"
                >
                  <motion.span
                    v-if="isItemActive(item)"
                    layoutId="activeSidebarIndicator"
                    class="absolute inset-0 rounded-lg bg-neutral-900"
                    :transition="{ type: 'spring', duration: 0.35, bounce: 0.15 }"
                  />

                  <span class="relative z-10 truncate">{{ item.label }}</span>

                  <span
                    v-if="item.badge"
                    class="relative z-10 min-w-5 h-5 px-1.5 flex items-center justify-center rounded-full text-[10px] font-semibold tabular-nums shrink-0"
                    :class="
                      isItemActive(item)
                        ? 'bg-neutral-800 text-white'
                        : item.badgeClass || 'bg-neutral-100 text-neutral-600'
                    "
                  >
                    {{ item.badge }}
                  </span>
                </button>
              </div>
            </motion.div>
          </AnimatePresence>
        </div>
      </div>
    </nav>

    <div class="shrink-0 p-2.5 border-t border-neutral-200/80">
      <div
        class="flex items-center p-1.5 rounded-lg transition-colors"
        :class="effectivelyCollapsed ? 'justify-center' : 'justify-between hover:bg-neutral-100'"
      >
        <button
          type="button"
          class="flex items-center gap-2.5 overflow-hidden text-left cursor-pointer"
          aria-label="Profile"
          :aria-expanded="effectivelyCollapsed ? activeFlyout?.id === 'profile' : undefined"
          :aria-haspopup="effectivelyCollapsed ? 'menu' : undefined"
          @mouseenter="effectivelyCollapsed ? openProfileFlyout($event) : undefined"
          @mouseleave="effectivelyCollapsed ? scheduleCloseFlyout() : undefined"
          @focus="effectivelyCollapsed ? openProfileFlyout($event) : undefined"
          @blur="effectivelyCollapsed ? scheduleCloseFlyout() : undefined"
          @click="navigateTo('/account/profile')"
        >
          <span
            class="size-8 rounded-full bg-neutral-900 text-white flex items-center justify-center font-semibold text-[11px] shrink-0 ring-2 ring-white shadow-sm"
          >
            {{ operatorInitials }}
          </span>
          <span
            v-if="!effectivelyCollapsed"
            class="flex flex-col overflow-hidden whitespace-nowrap"
          >
            <span class="text-[13px] font-medium text-neutral-900 truncate leading-tight">
              {{ authSession.operatorName }}
            </span>
            <span class="text-[11px] text-neutral-500 truncate leading-tight">
              {{ activeRoleLabel }}
            </span>
          </span>
        </button>

        <button
          v-if="!effectivelyCollapsed"
          type="button"
          class="size-8 flex items-center justify-center text-neutral-400 hover:text-neutral-900 hover:bg-white transition-colors cursor-pointer"
          title="Lock session"
          aria-label="Lock session"
          @click="showSignOutConfirm = true"
        >
          <Icon icon="lucide:lock" class="text-[15px]" aria-hidden="true" />
        </button>
      </div>
    </div>

    <ConfirmDialog
      v-model:open="showSignOutConfirm"
      title="Lock Session?"
      description="Locks your session and returns to login."
      confirm-label="Lock Session"
      tone="neutral"
      @confirm="confirmSignOut"
    />

    <SidebarCollapsedFlyout
      :collapsed="effectivelyCollapsed"
      :active-flyout="activeFlyout"
      :collapsed-tooltip="collapsedTooltip"
      @cancel-close="cancelCloseFlyout"
      @schedule-close="scheduleCloseFlyout"
    />
  </motion.aside>
</template>
