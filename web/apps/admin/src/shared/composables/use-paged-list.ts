import { computed, ref, shallowRef, watch, type ComputedRef, type Ref } from 'vue'
import { refDebounced } from '@vueuse/core'
import type { ListPagePayload, ListPageRequest } from '@/core/http/list-query'
import {
  useLiveResource,
  useSharedLiveResource,
  type LiveResource,
} from '@/shared/composables/use-live-resource'
import { describeError } from '@/shared/utils/errors'

export const SEARCH_DEBOUNCE_MS = 300
export const LOAD_MORE_ERROR = 'Unable to load more. Try again.'

export interface PagedListOptions<T> {
  sharedKey: string
  idOf: (item: T) => string | number
  search?: Ref<string>
  deps?: Ref<unknown>[]
  intervalMs?: number
  fallbackError?: string
}

export interface PagedList<T> {
  items: ComputedRef<T[]>
  loaded: ComputedRef<boolean>
  loading: Ref<boolean>
  error: Ref<string | null>
  hasMore: ComputedRef<boolean>
  canLoadMore: ComputedRef<boolean>
  loadingMore: Ref<boolean>
  loadMoreError: Ref<string | null>
  searching: ComputedRef<boolean>
  firstPage: LiveResource<ListPagePayload<T>>
  loadMore: () => Promise<void>
  refresh: () => Promise<void>
}

export function pagedListState<T>(list: PagedList<T>) {
  return {
    hasMore: list.hasMore,
    canLoadMore: list.canLoadMore,
    loadingMore: list.loadingMore,
    loadMoreError: list.loadMoreError,
    searching: list.searching,
    loaded: list.loaded,
    loading: list.loading,
    error: list.error,
    refresh: list.refresh,
    loadMore: list.loadMore,
  }
}

function nextCursorOf<T>(page: ListPagePayload<T> | null | undefined): string {
  return page?.has_more ? (page.next_cursor ?? '') : ''
}

export function usePagedList<T>(
  fetchPage: (request: ListPageRequest) => Promise<ListPagePayload<T>>,
  options: PagedListOptions<T>,
): PagedList<T> {
  const searchSource = options.search
  const typedSearch = computed(() => searchSource?.value.trim() ?? '')
  const appliedSearch = searchSource
    ? refDebounced(typedSearch, SEARCH_DEBOUNCE_MS)
    : computed(() => '')
  const filters = [appliedSearch, ...(options.deps ?? [])]
  const filterVersion = ref(0)
  watch(filters, () => (filterVersion.value += 1), { flush: 'sync' })

  const pageVersions = new WeakMap<ListPagePayload<T>, number>()
  async function fetchFirstPage(): Promise<ListPagePayload<T>> {
    const version = filterVersion.value
    const page = await fetchPage({ search: appliedSearch.value })
    pageVersions.set(page, version)
    return page
  }

  const liveOptions = { intervalMs: options.intervalMs, fallbackError: options.fallbackError }
  const firstPage =
    searchSource || options.deps?.length
      ? useLiveResource(fetchFirstPage, { ...liveOptions, deps: filters })
      : useSharedLiveResource(options.sharedKey, fetchFirstPage, liveOptions)

  const olderItems = shallowRef<T[]>([])
  const olderPageCount = ref(0)
  const olderNextCursor = ref('')
  const loadingMore = ref(false)
  const loadMoreError = ref<string | null>(null)
  let generation = 0

  function resetOlderPages(): void {
    generation += 1
    olderItems.value = []
    olderPageCount.value = 0
    olderNextCursor.value = ''
    loadingMore.value = false
    loadMoreError.value = null
  }

  watch(filterVersion, resetOlderPages, { flush: 'sync' })

  const nextCursor = computed(() =>
    olderPageCount.value > 0 ? olderNextCursor.value : nextCursorOf(firstPage.data.value),
  )

  const items = computed<T[]>(() => {
    const first = firstPage.data.value?.items ?? []
    if (olderItems.value.length === 0) return first
    const seen = new Set(first.map(options.idOf))
    return [...first, ...olderItems.value.filter((item) => !seen.has(options.idOf(item)))]
  })

  async function loadMore(): Promise<void> {
    const cursor = nextCursor.value
    if (!cursor || loadingMore.value) return
    const current = generation
    loadingMore.value = true
    loadMoreError.value = null
    try {
      const page = await fetchPage({ cursor, search: appliedSearch.value })
      if (current !== generation) return
      olderItems.value = [...olderItems.value, ...page.items]
      olderNextCursor.value = nextCursorOf(page)
      olderPageCount.value += 1
    } catch (error) {
      if (current === generation) loadMoreError.value = describeError(error, LOAD_MORE_ERROR)
    } finally {
      if (current === generation) loadingMore.value = false
    }
  }

  async function refresh(): Promise<void> {
    const pagesToReload = olderPageCount.value
    await firstPage.refresh()
    if (pagesToReload === 0) return
    generation += 1
    const current = generation
    loadingMore.value = false
    let cursor = nextCursorOf(firstPage.data.value)
    const reloaded: T[] = []
    let reloadedPages = 0
    try {
      while (cursor && reloadedPages < pagesToReload) {
        const page = await fetchPage({ cursor, search: appliedSearch.value })
        if (current !== generation) return
        reloaded.push(...page.items)
        reloadedPages += 1
        cursor = nextCursorOf(page)
      }
    } catch (error) {
      if (current === generation) loadMoreError.value = describeError(error, LOAD_MORE_ERROR)
      return
    }
    olderItems.value = reloaded
    olderPageCount.value = reloadedPages
    olderNextCursor.value = cursor
  }

  return {
    items,
    loaded: computed(() => firstPage.data.value !== null),
    loading: firstPage.loading,
    error: firstPage.error,
    hasMore: computed(() =>
      olderPageCount.value > 0
        ? olderNextCursor.value !== ''
        : Boolean(firstPage.data.value?.has_more),
    ),
    canLoadMore: computed(() => nextCursor.value !== ''),
    loadingMore,
    loadMoreError,
    searching: computed(() => {
      if (typedSearch.value !== appliedSearch.value) return true
      const page = firstPage.data.value
      return firstPage.loading.value && (!page || pageVersions.get(page) !== filterVersion.value)
    }),
    firstPage,
    loadMore,
    refresh,
  }
}
