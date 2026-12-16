import { computed, type Ref } from 'vue'
import { fetchDriverEarnings, fetchWalletLedger } from '@/features/payments/data/payments-api'
import {
  toDriverEarningsRecord,
  toWalletLedgerEntry,
} from '@/features/payments/domain/payment-records'
import { PAYMENTS_REFRESH_MS } from '@/features/payments/composables/use-settlements'
import type { DriverEarningsRecord, WalletLedgerEntry } from '@/features/payments/types'
import { pagedListState, usePagedList, useSharedLiveResource } from '@/shared'

export interface WalletLedgerOptions {
  search?: Ref<string>
}

export function useWalletLedger(options: WalletLedgerOptions = {}) {
  const list = usePagedList(fetchWalletLedger, {
    sharedKey: 'wallet-ledger',
    idOf: (entry) => entry.id,
    search: options.search,
    intervalMs: PAYMENTS_REFRESH_MS,
    fallbackError: 'Unable to load wallet entries. Check your connection and try again.',
  })
  const entries = computed<WalletLedgerEntry[]>(() => list.items.value.map(toWalletLedgerEntry))
  return { entries, ...pagedListState(list) }
}

export function useDriverEarnings() {
  const resource = useSharedLiveResource('driver-earnings', fetchDriverEarnings, {
    intervalMs: PAYMENTS_REFRESH_MS,
    fallbackError: 'Unable to load driver earnings. Check your connection and try again.',
  })
  const earnings = computed<DriverEarningsRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toDriverEarningsRecord),
  )
  return {
    earnings,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}
