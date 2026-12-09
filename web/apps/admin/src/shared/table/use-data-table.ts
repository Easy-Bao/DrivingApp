import { computed, ref, toValue, watch, type MaybeRefOrGetter, type WatchSource } from 'vue'

export type SortDirection = 'asc' | 'desc'

export type SortAccessor<T> = (item: T) => string | number | null | undefined

export interface SortState {
  key: string
  direction: SortDirection
}

export interface UseDataTableOptions<T = unknown> {
  initialPageSize?: number
  resetDeps?: readonly WatchSource[]
  sortAccessors?: Readonly<Record<string, SortAccessor<T>>>
  initialSort?: SortState
}

const sortCollator = new Intl.Collator(undefined, { numeric: true, sensitivity: 'base' })

function compareSortValues(
  left: string | number | null | undefined,
  right: string | number | null | undefined,
): number {
  const leftMissing = left === null || left === undefined || left === ''
  const rightMissing = right === null || right === undefined || right === ''
  if (leftMissing || rightMissing) {
    return leftMissing === rightMissing ? 0 : leftMissing ? 1 : -1
  }
  if (typeof left === 'number' && typeof right === 'number') {
    return left - right
  }
  return sortCollator.compare(String(left), String(right))
}

function normalizePositiveInt(value: number, fallback: number): number {
  if (!Number.isFinite(value)) return fallback
  return Math.max(1, Math.floor(value))
}

export function useDataTable<T>(
  source: MaybeRefOrGetter<readonly T[]>,
  options: UseDataTableOptions<T> = {},
) {
  const itemsPerPage = ref(normalizePositiveInt(options.initialPageSize ?? 10, 10))
  const requestedPage = ref(1)
  const sortState = ref<SortState | null>(
    options.initialSort && options.sortAccessors?.[options.initialSort.key]
      ? { ...options.initialSort }
      : null,
  )

  const items = computed<readonly T[]>(() => {
    const rows = toValue(source)
    const state = sortState.value
    const accessor = state ? options.sortAccessors?.[state.key] : undefined
    if (!state || !accessor) return rows
    const factor = state.direction === 'asc' ? 1 : -1
    return rows
      .map((row, index) => ({ row, index, value: accessor(row) }))
      .sort((left, right) => {
        const leftMissing = left.value === null || left.value === undefined || left.value === ''
        const rightMissing = right.value === null || right.value === undefined || right.value === ''
        const compared = compareSortValues(left.value, right.value)
        const directed = leftMissing || rightMissing ? compared : compared * factor
        return directed || left.index - right.index
      })
      .map((entry) => entry.row)
  })
  const totalItems = computed(() => items.value.length)
  const totalPages = computed(() => Math.max(1, Math.ceil(totalItems.value / itemsPerPage.value)))

  const currentPage = computed({
    get: () => Math.min(totalPages.value, Math.max(1, requestedPage.value)),
    set: (page: number) => {
      requestedPage.value = Math.min(totalPages.value, Math.max(1, normalizePositiveInt(page, 1)))
    },
  })

  watch(totalPages, (nextTotal) => {
    if (requestedPage.value > nextTotal) {
      requestedPage.value = nextTotal
    }
  })

  const startIndex = computed(() => {
    if (totalItems.value === 0) return 0
    return (currentPage.value - 1) * itemsPerPage.value
  })

  const paginatedItems = computed(() => {
    return items.value.slice(startIndex.value, startIndex.value + itemsPerPage.value)
  })

  function setPage(page: number): void {
    currentPage.value = page
  }

  function setItemsPerPage(size: number): void {
    itemsPerPage.value = normalizePositiveInt(size, 1)
    requestedPage.value = 1
  }

  function resetPage(): void {
    requestedPage.value = 1
  }

  function toggleSort(key: string): void {
    if (!options.sortAccessors?.[key]) return
    const current = sortState.value
    if (!current || current.key !== key) {
      sortState.value = { key, direction: 'asc' }
    } else if (current.direction === 'asc') {
      sortState.value = { key, direction: 'desc' }
    } else {
      sortState.value = null
    }
    resetPage()
  }

  function getSortDirection(key: string): SortDirection | null {
    return sortState.value?.key === key ? sortState.value.direction : null
  }

  if (options.resetDeps && options.resetDeps.length > 0) {
    watch([...options.resetDeps], resetPage)
  }

  return {
    currentPage,
    itemsPerPage,
    totalItems,
    totalPages,
    paginatedItems,
    setPage,
    setItemsPerPage,
    resetPage,
    sortState,
    toggleSort,
    getSortDirection,
  }
}
