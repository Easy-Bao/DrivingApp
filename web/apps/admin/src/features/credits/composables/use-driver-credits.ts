import { computed, ref, shallowRef, watch } from 'vue'
import {
  fetchDriverCreditEntries,
  fetchDriverCreditSummary,
  type CreditEntryPayload,
} from '@/features/credits/data/credits-api'
import { toCreditEntryRecord } from '@/features/credits/domain/credit-entries'
import { describeError, useLiveResource } from '@/shared'

async function loadBalanceAndNewestEntries(driverId: number) {
  const [summary, page] = await Promise.all([
    fetchDriverCreditSummary(driverId),
    fetchDriverCreditEntries(driverId),
  ])
  return { summary, page }
}

// The two reads can straddle a booking charge; the newest entry's balance must equal the account balance.
async function loadConsistentFirstPage(driverId: number) {
  for (let attempt = 0; attempt < 2; attempt += 1) {
    const loaded = await loadBalanceAndNewestEntries(driverId)
    const newest = loaded.page.items[0]
    if (!newest || newest.balance_after === loaded.summary.balance) return loaded
  }
  throw new Error('The balance changed while loading.')
}

export function useDriverCredits(driverId: number) {
  const firstPage = useLiveResource(() => loadConsistentFirstPage(driverId), {
    fallbackError: "Unable to load this driver's credits. Try again.",
  })
  const olderEntries = shallowRef<CreditEntryPayload[]>([])
  const nextBefore = ref<number | null>(null)
  const loadingMore = ref(false)
  const loadMoreError = ref<string | null>(null)

  watch(firstPage.data, (loaded) => {
    olderEntries.value = []
    loadMoreError.value = null
    nextBefore.value = loaded?.page.next_before ?? null
  })

  async function loadMore(): Promise<void> {
    const before = nextBefore.value
    if (!before || loadingMore.value) return
    loadingMore.value = true
    loadMoreError.value = null
    try {
      const page = await fetchDriverCreditEntries(driverId, before)
      if (nextBefore.value !== before) return
      olderEntries.value = [...olderEntries.value, ...page.items]
      nextBefore.value = page.next_before
    } catch (cause) {
      loadMoreError.value = describeError(cause, 'Unable to load older entries. Try again.')
    } finally {
      loadingMore.value = false
    }
  }

  return {
    summary: computed(() => firstPage.data.value?.summary ?? null),
    entries: computed(() =>
      [...(firstPage.data.value?.page.items ?? []), ...olderEntries.value].map(toCreditEntryRecord),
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
