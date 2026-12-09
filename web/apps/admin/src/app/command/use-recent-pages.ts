import { ref } from 'vue'

const STORAGE_KEY = 'easyride_console_recent_pages_v1'
const MAX_RECENT_PAGES = 5

function readStoredPaths(): string[] {
  if (typeof window === 'undefined' || typeof window.localStorage === 'undefined') return []
  try {
    const parsed = JSON.parse(window.localStorage.getItem(STORAGE_KEY) ?? '[]') as unknown
    if (!Array.isArray(parsed)) return []
    return parsed
      .filter((value): value is string => typeof value === 'string' && value.startsWith('/'))
      .slice(0, MAX_RECENT_PAGES)
  } catch {
    return []
  }
}

function writeStoredPaths(paths: readonly string[]): void {
  if (typeof window === 'undefined' || typeof window.localStorage === 'undefined') return
  try {
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(paths))
  } catch {
    return
  }
}

const recentPaths = ref<string[]>(readStoredPaths())

export function useRecentPages() {
  function recordVisit(path: string): void {
    const next = [path, ...recentPaths.value.filter((existing) => existing !== path)].slice(
      0,
      MAX_RECENT_PAGES,
    )
    recentPaths.value = next
    writeStoredPaths(next)
  }

  function clearRecentPages(): void {
    recentPaths.value = []
    writeStoredPaths([])
  }

  return { recentPaths, recordVisit, clearRecentPages }
}
