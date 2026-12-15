import { computed } from 'vue'
import { fetchDriverEarnings, fetchWalletLedger } from '@/features/payments/data/payments-api'
import {
  toDriverEarningsRecord,
  toWalletLedgerEntry,
} from '@/features/payments/domain/payment-records'
import { PAYMENTS_REFRESH_MS } from '@/features/payments/composables/use-settlements'
import type { DriverEarningsRecord, WalletLedgerEntry } from '@/features/payments/types'
import { useSharedLiveResource } from '@/shared'

export function useWalletLedger() {
  const resource = useSharedLiveResource('wallet-ledger', fetchWalletLedger, {
    intervalMs: PAYMENTS_REFRESH_MS,
    fallbackError: 'Unable to load wallet entries. Check your connection and try again.',
  })
  const entries = computed<WalletLedgerEntry[]>(() =>
    (resource.data.value?.items ?? []).map(toWalletLedgerEntry),
  )
  return {
    entries,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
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
