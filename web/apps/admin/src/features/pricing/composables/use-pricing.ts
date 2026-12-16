import { computed } from 'vue'
import { useAuditLogs } from '@/features/settings'
import { fetchPricing, savePricing } from '@/features/pricing/data/pricing-api'
import { toPricingSnapshot, toPricingValuesPayload } from '@/features/pricing/domain/pricing'
import type { FareValues, PricingSaveResult } from '@/features/pricing/types'
import { describeLoadError, useSharedLiveResource } from '@/shared'

export const PRICING_REFRESH_MS = 60_000

export function usePricing() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('pricing', fetchPricing, {
    intervalMs: PRICING_REFRESH_MS,
    fallbackError: 'Unable to load pricing. Check your connection and try again.',
  })
  const snapshot = computed(() =>
    resource.data.value ? toPricingSnapshot(resource.data.value) : null,
  )

  async function save(values: FareValues): Promise<PricingSaveResult> {
    const previous = snapshot.value?.pricing
    try {
      resource.data.value = await savePricing(toPricingValuesPayload(values))
    } catch (error) {
      return { ok: false, error: describeLoadError(error, 'Unable to save prices. Try again.') }
    }
    appendAuditLog({
      action: 'PRICING_UPDATED',
      targetEntity: 'Fares and commission',
      severity: 'Warning',
      payload: {
        previous: previous
          ? {
              baseFareCentavos: previous.baseFareCentavos,
              perKilometerCentavos: previous.perKilometerCentavos,
              commissionBps: previous.commissionBps,
            }
          : null,
        next: values,
      },
    })
    return { ok: true }
  }

  return {
    snapshot,
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    save,
  }
}
