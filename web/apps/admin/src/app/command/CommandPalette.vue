<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, useId, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import {
  buildCommandEntries,
  rankCommandEntries,
  type CommandEntry,
} from '@/app/command/command-search'
import { useRecentPages } from '@/app/command/use-recent-pages'
import { navigationGroups, pinnedNavItems } from '@/app/navigation/menu'
import { canRoleAccessPath, useAuthSession } from '@/core'

interface CommandSection {
  id: string
  label: string
  entries: { entry: CommandEntry; index: number }[]
}

const props = defineProps<{
  open: boolean
}>()

const emit = defineEmits<{
  (e: 'update:open', value: boolean): void
}>()

const route = useRoute()
const router = useRouter()
const authSession = useAuthSession()
const { recentPaths, recordVisit } = useRecentPages()

const listboxId = useId()
const query = ref('')
const activeIndex = ref(0)
const inputRef = ref<HTMLInputElement | null>(null)
const listRef = ref<HTMLDivElement | null>(null)
let previousFocusedElement: HTMLElement | null = null

const accessibleEntries = computed<CommandEntry[]>(() => {
  const role = authSession.value.role
  if (!role) return []
  return buildCommandEntries(pinnedNavItems, navigationGroups).filter((entry) =>
    canRoleAccessPath(role, entry.path),
  )
})

const sections = computed<CommandSection[]>(() => {
  const trimmed = query.value.trim()
  let nextIndex = 0
  const indexed = (entries: CommandEntry[]) =>
    entries.map((entry) => ({ entry, index: nextIndex++ }))

  if (trimmed) {
    const matches = rankCommandEntries(accessibleEntries.value, trimmed)
    return matches.length > 0
      ? [{ id: 'results', label: 'Results', entries: indexed(matches) }]
      : []
  }

  const recent = recentPaths.value
    .map((path) => accessibleEntries.value.find((entry) => entry.path === path))
    .filter((entry): entry is CommandEntry => Boolean(entry))
  const result: CommandSection[] = []
  if (recent.length > 0) {
    result.push({ id: 'recent', label: 'Recent', entries: indexed(recent) })
  }
  result.push({ id: 'pages', label: 'All pages', entries: indexed(accessibleEntries.value) })
  return result
})

const flatEntries = computed(() => sections.value.flatMap((section) => section.entries))
const activeEntry = computed(() => flatEntries.value[activeIndex.value]?.entry ?? null)

function getOptionId(index: number): string {
  return `${listboxId}-option-${index}`
}

function close(): void {
  emit('update:open', false)
}

function selectEntry(entry: CommandEntry): void {
  close()
  if (entry.path !== route.path) {
    void router.push(entry.path)
  }
}

function moveActive(delta: number): void {
  const total = flatEntries.value.length
  if (total === 0) return
  activeIndex.value = (activeIndex.value + delta + total) % total
  void nextTick(() => {
    listRef.value
      ?.querySelector<HTMLElement>(`#${CSS.escape(getOptionId(activeIndex.value))}`)
      ?.scrollIntoView({ block: 'nearest' })
  })
}

function onPanelKeydown(event: KeyboardEvent): void {
  if (event.key === 'ArrowDown') {
    event.preventDefault()
    moveActive(1)
  } else if (event.key === 'ArrowUp') {
    event.preventDefault()
    moveActive(-1)
  } else if (event.key === 'Enter') {
    event.preventDefault()
    if (activeEntry.value) selectEntry(activeEntry.value)
  } else if (event.key === 'Escape') {
    event.preventDefault()
    close()
  } else if (event.key === 'Tab') {
    event.preventDefault()
    inputRef.value?.focus()
  }
}

function onGlobalKeydown(event: KeyboardEvent): void {
  if ((event.metaKey || event.ctrlKey) && !event.altKey && event.key.toLowerCase() === 'k') {
    event.preventDefault()
    emit('update:open', !props.open)
  }
}

watch(query, () => {
  activeIndex.value = 0
})

watch(
  () => props.open,
  async (isOpen) => {
    if (isOpen) {
      if (typeof document !== 'undefined' && document.activeElement instanceof HTMLElement) {
        previousFocusedElement = document.activeElement
      }
      query.value = ''
      activeIndex.value = 0
      await nextTick()
      inputRef.value?.focus()
    } else {
      if (previousFocusedElement?.isConnected) previousFocusedElement.focus()
      previousFocusedElement = null
    }
  },
)

watch(
  () => route.path,
  (path) => {
    if (accessibleEntries.value.some((entry) => entry.path === path)) {
      recordVisit(path)
    }
  },
  { immediate: true },
)

onMounted(() => {
  document.addEventListener('keydown', onGlobalKeydown)
})

onBeforeUnmount(() => {
  document.removeEventListener('keydown', onGlobalKeydown)
})
</script>

<template>
  <Teleport to="body">
    <div
      v-if="open"
      data-test="command-palette"
      class="fixed inset-0 z-[70] flex items-start justify-center bg-neutral-950/40 px-3 pt-[12vh] sm:px-4"
      @mousedown.self="close"
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label="Command menu"
        class="w-full max-w-xl overflow-hidden rounded-2xl bg-white shadow-overlay ring-1 ring-neutral-950/8"
        @keydown="onPanelKeydown"
      >
        <div class="flex h-12 items-center gap-2.5 border-b border-neutral-100 px-4">
          <Icon
            icon="lucide:search"
            class="shrink-0 text-base text-neutral-400"
            aria-hidden="true"
          />
          <input
            ref="inputRef"
            v-model="query"
            type="text"
            role="combobox"
            aria-expanded="true"
            aria-autocomplete="list"
            :aria-controls="listboxId"
            :aria-activedescendant="activeEntry ? getOptionId(activeIndex) : undefined"
            aria-label="Search pages"
            placeholder="Search pages, queues, and settings"
            autocomplete="off"
            spellcheck="false"
            class="h-full min-w-0 flex-1 rounded-none bg-transparent text-sm text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus-visible:outline-none"
          />
          <kbd
            class="hidden rounded-md border border-neutral-200 bg-neutral-50 px-1.5 py-0.5 font-sans text-[10px] font-medium text-neutral-500 sm:inline-block"
          >
            Esc
          </kbd>
        </div>

        <div
          :id="listboxId"
          ref="listRef"
          role="listbox"
          aria-label="Pages"
          class="max-h-[min(60vh,420px)] overflow-y-auto overscroll-contain p-1.5"
        >
          <div
            v-for="section in sections"
            :key="section.id"
            role="group"
            :aria-label="section.label"
          >
            <div class="px-2.5 pb-1 pt-2 text-[11px] font-medium text-neutral-400">
              {{ section.label }}
            </div>
            <button
              v-for="item in section.entries"
              :id="getOptionId(item.index)"
              :key="`${section.id}-${item.entry.id}`"
              type="button"
              role="option"
              tabindex="-1"
              :aria-selected="item.index === activeIndex"
              class="flex h-10 w-full cursor-pointer items-center gap-3 rounded-lg px-2.5 text-left text-[13px]"
              :class="
                item.index === activeIndex ? 'bg-neutral-100 text-neutral-950' : 'text-neutral-600'
              "
              @mousemove="activeIndex = item.index"
              @click="selectEntry(item.entry)"
            >
              <Icon
                :icon="item.entry.icon"
                class="shrink-0 text-[15px]"
                :class="item.index === activeIndex ? 'text-neutral-900' : 'text-neutral-400'"
                aria-hidden="true"
              />
              <span class="min-w-0 flex-1 truncate font-medium">{{ item.entry.label }}</span>
              <span class="max-w-[40%] shrink-0 truncate text-[11px] text-neutral-400">
                {{ item.entry.group }}
              </span>
            </button>
          </div>

          <p
            v-if="flatEntries.length === 0"
            class="px-3 py-10 text-center text-[13px] text-neutral-500"
          >
            No pages match "{{ query.trim() }}"
          </p>
        </div>
      </div>
    </div>
  </Teleport>
</template>
