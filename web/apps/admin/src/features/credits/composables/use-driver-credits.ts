import { computed, ref, shallowRef, watch } from 'vue'
import {
  fetchDriverCreditEntries,
  type CreditEntryPayload,
} from '@/features/credits/data/credits-api'
import { toCreditEntryRecord } from '@/features/credits/domain/credit-entries'
import { describeError, useLiveResource } from '@/shared'

export function useDriverCredits(driverId: number) {
  const firstPage = useLiveResource(() => fetchDriverCreditEntries(driverId), {
    fallbackError: "Unable to load this driver's credits. Try again.",
  })
  const olderEntries = shallowRef<CreditEntryPayload[]>([])
  const nextBefore = ref<number | null>(null)
  const loadingMore = ref(false)
  const loadMoreError = ref<string | null>(null)
  let generation = 0

  watch(
    firstPage.data,
    (loaded) => {
      generation += 1
      olderEntries.value = []
      loadingMore.value = false
      loadMoreError.value = null
      nextBefore.value = loaded?.next_before ?? null
    },
    { flush: 'sync' },
  )

  async function loadMore(): Promise<void> {
    const before = nextBefore.value
    if (!before || loadingMore.value) return
    const current = generation
    loadingMore.value = true
    loadMoreError.value = null
    try {
      const page = await fetchDriverCreditEntries(driverId, before)
      if (generation !== current) return
      olderEntries.value = [...olderEntries.value, ...page.items]
      nextBefore.value = page.next_before
    } catch (cause) {
      if (generation === current) {
        loadMoreError.value = describeError(cause, 'Unable to load older entries. Try again.')
      }
    } finally {
      if (generation === current) loadingMore.value = false
    }
  }

  return {
    summary: computed(() => firstPage.data.value?.summary ?? null),
    entries: computed(() =>
      [...(firstPage.data.value?.items ?? []), ...olderEntries.value].map(toCreditEntryRecord),
    ),
    loaded: computed(() => firstPage.data.value !== null),
    loading: firstPage.loading,
    error: firstPage.error,
    refresh: firstPage.refresh,
    canLoadMore: computed(() => nextBefore.value !== null),
    loadingMore,
    loadMoreError,
    loadMore,
  }
}
