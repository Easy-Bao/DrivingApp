import { flushPromises } from '@vue/test-utils'
import { SEARCH_DEBOUNCE_MS } from '@/shared'

export async function waitForSearch(): Promise<void> {
  await new Promise((resolve) => setTimeout(resolve, SEARCH_DEBOUNCE_MS + 20))
  await flushPromises()
}
