import { useLocalStorage, type Serializer } from '@vueuse/core'

const STORAGE_KEY = 'easyride_console_recent_pages_v1'
const MAX_RECENT_PAGES = 5

const recentPathsSerializer: Serializer<string[]> = {
  read(raw) {
    try {
      const parsed = JSON.parse(raw) as unknown
      if (!Array.isArray(parsed)) return []
      return parsed
        .filter((value): value is string => typeof value === 'string' && value.startsWith('/'))
        .slice(0, MAX_RECENT_PAGES)
    } catch {
      return []
    }
  },
  write: (paths) => JSON.stringify(paths),
}

const recentPaths = useLocalStorage<string[]>(STORAGE_KEY, [], {
  serializer: recentPathsSerializer,
  onError: () => undefined,
})

export function useRecentPages() {
  function recordVisit(path: string): void {
    recentPaths.value = [path, ...recentPaths.value.filter((existing) => existing !== path)].slice(
      0,
      MAX_RECENT_PAGES,
    )
  }

  function clearRecentPages(): void {
    recentPaths.value = []
  }

  return { recentPaths, recordVisit, clearRecentPages }
}
