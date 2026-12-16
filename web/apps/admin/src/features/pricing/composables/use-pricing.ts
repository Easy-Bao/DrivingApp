import { computed } from 'vue'
import { fetchPricing, savePricing } from '@/features/pricing/data/pricing-api'
import { toPricingSnapshot, toPricingValuesPayload } from '@/features/pricing/domain/pricing'
import type { FareValues } from '@/features/pricing/types'
import { attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'

export const PRICING_REFRESH_MS = 60_000

export function usePricing() {
  const resource = useSharedLiveResource('pricing', fetchPricing, {
    intervalMs: PRICING_REFRESH_MS,
    fallbackError: 'Unable to load pricing. Check your connection and try again.',
  })
  const snapshot = computed(() =>
    resource.data.value ? toPricingSnapshot(resource.data.value) : null,
  )

  async function save(values: FareValues): Promise<ActionResult> {
    const attempt = await attemptAction(
      () => savePricing(toPricingValuesPayload(values)),
      'Unable to save prices. Try again.',
    )
    if (attempt.ok) resource.data.value = attempt.value
    return attempt
  }

  return {
    snapshot,
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    save,
  }
}
