import { computed, ref } from 'vue'
import { HttpClientError } from '@/core/http/http-client'
import {
  fetchPaymentDetails,
  fetchPaymentQRCode,
  savePaymentDetails,
  type PaymentDetailsInput,
} from '@/features/credits/data/credits-api'
import { toPaymentDetailsRecord } from '@/features/credits/domain/top-up-records'
import { usePrivateImage } from '@/features/credits/composables/use-top-ups'
import type { PaymentDetailsRecord } from '@/features/credits/types'
import { attemptAction, describeError, type ActionResult } from '@/shared'

export const MAX_QR_CODE_BYTES = 5 * 1024 * 1024

export function usePaymentDetails() {
  const details = ref<PaymentDetailsRecord | null>(null)
  const loading = ref(false)
  const loaded = ref(false)
  const missing = ref(false)
  const error = ref<string | null>(null)
  const qrCode = usePrivateImage(
    () => fetchPaymentQRCode(),
    'Unable to open the QR code. Try again.',
  )

  async function load() {
    loading.value = true
    error.value = null
    try {
      details.value = toPaymentDetailsRecord(await fetchPaymentDetails())
      missing.value = false
      await qrCode.open(0)
    } catch (loadError) {
      if (loadError instanceof HttpClientError && loadError.status === 404) {
        details.value = null
        missing.value = true
        qrCode.release()
      } else {
        error.value = describeError(loadError, 'Unable to load top-up payment details.')
      }
    } finally {
      loading.value = false
      loaded.value = true
    }
  }

  async function save(input: PaymentDetailsInput): Promise<ActionResult> {
    const attempt = await attemptAction(
      () => savePaymentDetails(input),
      'Unable to save the payment details. Try again.',
    )
    if (!attempt.ok) return attempt
    details.value = toPaymentDetailsRecord(attempt.value)
    missing.value = false
    await qrCode.open(0)
    return { ok: true }
  }

  void load()

  return {
    details,
    loading,
    loaded,
    missing,
    error,
    qrCodeUrl: computed(() => qrCode.url.value),
    qrCodeLoading: computed(() => qrCode.loading.value),
    qrCodeError: computed(() => qrCode.error.value),
    retryQrCode: () => qrCode.open(0),
    refresh: load,
    save,
  }
}
