import { ref } from 'vue'
import type { AttentionItem } from '@/app/navigation/use-attention-queue'

const STORAGE_KEY = 'rideco_admin_notification_state_v1'

interface PersistedNotificationState {
  readEntries: Record<string, true>
  readCategories: Record<string, number>
  dismissedEntries: Record<string, true>
}

function entryKey(navId: string, entryId: string): string {
  return `${navId}:${entryId}`
}

function getStorage(): Storage | null {
  if (typeof window === 'undefined' || import.meta.env.MODE === 'test') return null
  try {
    return window.localStorage
  } catch {
    return null
  }
}

function readStorage(): PersistedNotificationState {
  const empty: PersistedNotificationState = {
    readEntries: {},
    readCategories: {},
    dismissedEntries: {},
  }
  const storage = getStorage()
  if (!storage) return empty
  try {
    const raw = storage.getItem(STORAGE_KEY)
    if (!raw) return empty
    const parsed = JSON.parse(raw) as Partial<PersistedNotificationState>
    return {
      readEntries:
        parsed.readEntries && typeof parsed.readEntries === 'object' ? parsed.readEntries : {},
      readCategories:
        parsed.readCategories && typeof parsed.readCategories === 'object'
          ? parsed.readCategories
          : {},
      dismissedEntries:
        parsed.dismissedEntries && typeof parsed.dismissedEntries === 'object'
          ? parsed.dismissedEntries
          : {},
    }
  } catch {
    return empty
  }
}

function writeStorage(state: PersistedNotificationState): void {
  const storage = getStorage()
  if (!storage) return
  try {
    storage.setItem(STORAGE_KEY, JSON.stringify(state))
  } catch {
    // Ignore storage quota or private-mode failures.
  }
}

const initial = readStorage()
const readEntries = ref<Record<string, true>>(initial.readEntries)
const readCategories = ref<Record<string, number>>(initial.readCategories)
const dismissedEntries = ref<Record<string, true>>(initial.dismissedEntries)

function persist(): void {
  writeStorage({
    readEntries: readEntries.value,
    readCategories: readCategories.value,
    dismissedEntries: dismissedEntries.value,
  })
}

export function resetNotificationStateForTesting(): void {
  readEntries.value = {}
  readCategories.value = {}
  dismissedEntries.value = {}
  const storage = getStorage()
  if (storage) {
    try {
      storage.removeItem(STORAGE_KEY)
    } catch {
      // Ignore storage failures in tests.
    }
  }
}

export function useNotificationState() {
  function isEntryDismissed(navId: string, entryId: string): boolean {
    return Boolean(dismissedEntries.value[entryKey(navId, entryId)])
  }

  function isCategoryMarkedRead(item: AttentionItem): boolean {
    const markedCount = readCategories.value[item.navId]
    return markedCount !== undefined && item.count <= markedCount
  }

  function isEntryRead(item: AttentionItem, entryId: string): boolean {
    if (isCategoryMarkedRead(item)) return true
    return Boolean(readEntries.value[entryKey(item.navId, entryId)])
  }

  function visibleEntriesForItem(item: AttentionItem) {
    return item.entries.filter((entry) => !isEntryDismissed(item.navId, entry.id))
  }

  function dismissedCountForItem(item: AttentionItem): number {
    return item.entries.reduce(
      (count, entry) => count + (isEntryDismissed(item.navId, entry.id) ? 1 : 0),
      0,
    )
  }

  function effectiveCountForItem(item: AttentionItem): number {
    return Math.max(0, item.count - dismissedCountForItem(item))
  }

  function unreadCountForItem(item: AttentionItem): number {
    const effective = effectiveCountForItem(item)
    if (effective === 0) return 0
    if (isCategoryMarkedRead(item)) return 0
    const activeEntries = visibleEntriesForItem(item)
    const readInActive = activeEntries.reduce(
      (count, entry) => count + (readEntries.value[entryKey(item.navId, entry.id)] ? 1 : 0),
      0,
    )
    return Math.max(0, effective - readInActive)
  }

  function markEntryRead(navId: string, entryId: string): void {
    const key = entryKey(navId, entryId)
    if (readEntries.value[key]) return
    readEntries.value = { ...readEntries.value, [key]: true }
    persist()
  }

  function markEntryUnread(item: AttentionItem, entryId: string): void {
    const targetKey = entryKey(item.navId, entryId)
    const nextRead = { ...readEntries.value }
    if (isCategoryMarkedRead(item)) {
      for (const entry of visibleEntriesForItem(item)) {
        const key = entryKey(item.navId, entry.id)
        if (key !== targetKey) nextRead[key] = true
      }
      const nextCategories = { ...readCategories.value }
      delete nextCategories[item.navId]
      readCategories.value = nextCategories
    }
    delete nextRead[targetKey]
    readEntries.value = nextRead
    persist()
  }

  function toggleEntryRead(item: AttentionItem, entryId: string): void {
    if (isEntryRead(item, entryId)) {
      markEntryUnread(item, entryId)
    } else {
      markEntryRead(item.navId, entryId)
    }
  }

  function dismissEntry(navId: string, entryId: string): void {
    const key = entryKey(navId, entryId)
    if (dismissedEntries.value[key]) return
    dismissedEntries.value = { ...dismissedEntries.value, [key]: true }
    persist()
  }

  function restoreDismissed(): void {
    if (Object.keys(dismissedEntries.value).length === 0) return
    dismissedEntries.value = {}
    persist()
  }

  function markAllRead(items: readonly AttentionItem[]): void {
    const nextRead = { ...readEntries.value }
    const nextCategories = { ...readCategories.value }
    for (const item of items) {
      nextCategories[item.navId] = item.count
      for (const entry of visibleEntriesForItem(item)) {
        nextRead[entryKey(item.navId, entry.id)] = true
      }
    }
    readEntries.value = nextRead
    readCategories.value = nextCategories
    persist()
  }

  function markAllUnread(items: readonly AttentionItem[]): void {
    const nextRead = { ...readEntries.value }
    const nextCategories = { ...readCategories.value }
    for (const item of items) {
      delete nextCategories[item.navId]
      for (const entry of item.entries) {
        delete nextRead[entryKey(item.navId, entry.id)]
      }
    }
    readEntries.value = nextRead
    readCategories.value = nextCategories
    persist()
  }

  return {
    isEntryDismissed,
    isEntryRead,
    visibleEntriesForItem,
    dismissedCountForItem,
    effectiveCountForItem,
    unreadCountForItem,
    markEntryRead,
    markEntryUnread,
    toggleEntryRead,
    dismissEntry,
    restoreDismissed,
    markAllRead,
    markAllUnread,
  }
}
