import { toValue, type MaybeRefOrGetter } from 'vue'
import { onKeyStroke } from '@vueuse/core'

export function useEscapeKey(enabled: MaybeRefOrGetter<boolean>, onEscape: () => void): void {
  onKeyStroke('Escape', (event) => {
    if (event.defaultPrevented) return
    if (toValue(enabled)) onEscape()
  })
}
