import { ref } from 'vue'
import { useSupported, useTimeoutFn } from '@vueuse/core'

export const COPY_FAILED_MESSAGE = 'Unable to copy. Select the text and copy it manually.'

export function useClipboardCopy(successLabel = 'Copied to clipboard', durationMs = 2000) {
  const copied = ref(false)
  const failed = ref(false)
  const toastMessage = ref<string | null>(null)
  const isSupported = useSupported(() => Boolean(navigator.clipboard?.writeText))

  const resetTimer = useTimeoutFn(() => clear(), durationMs, { immediate: false })

  function clear(): void {
    resetTimer.stop()
    copied.value = false
    failed.value = false
    toastMessage.value = null
  }

  async function copy(value: string): Promise<boolean> {
    let succeeded = false
    if (isSupported.value) {
      try {
        await navigator.clipboard.writeText(value)
        succeeded = true
      } catch {
        succeeded = false
      }
    }
    copied.value = succeeded
    failed.value = !succeeded
    toastMessage.value = succeeded ? successLabel : COPY_FAILED_MESSAGE
    resetTimer.start()
    return succeeded
  }

  return { copied, failed, toastMessage, copy, clear }
}
