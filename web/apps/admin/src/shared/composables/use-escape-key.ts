import { onScopeDispose, toValue, watch, type MaybeRefOrGetter } from 'vue'

interface EscapeHandlerEntry {
  enabled: MaybeRefOrGetter<boolean>
  onEscape: () => void
}

const activeHandlers: EscapeHandlerEntry[] = []
let listening = false

function handleWindowKeydown(event: KeyboardEvent) {
  if (event.key !== 'Escape' || event.defaultPrevented) return
  for (let index = activeHandlers.length - 1; index >= 0; index -= 1) {
    const entry = activeHandlers[index]!
    if (toValue(entry.enabled)) {
      event.preventDefault()
      entry.onEscape()
      return
    }
  }
}

function syncListener() {
  if (typeof window === 'undefined') return
  if (activeHandlers.length > 0 && !listening) {
    window.addEventListener('keydown', handleWindowKeydown)
    listening = true
  } else if (activeHandlers.length === 0 && listening) {
    window.removeEventListener('keydown', handleWindowKeydown)
    listening = false
  }
}

function activate(entry: EscapeHandlerEntry) {
  const existingIndex = activeHandlers.indexOf(entry)
  if (existingIndex !== -1) {
    activeHandlers.splice(existingIndex, 1)
  }
  activeHandlers.push(entry)
  syncListener()
}

function deactivate(entry: EscapeHandlerEntry) {
  const existingIndex = activeHandlers.indexOf(entry)
  if (existingIndex !== -1) {
    activeHandlers.splice(existingIndex, 1)
  }
  syncListener()
}

export function useEscapeKey(enabled: MaybeRefOrGetter<boolean>, onEscape: () => void): void {
  const entry: EscapeHandlerEntry = { enabled, onEscape }

  watch(
    () => Boolean(toValue(enabled)),
    (isEnabled) => {
      if (isEnabled) {
        activate(entry)
      } else {
        deactivate(entry)
      }
    },
    { immediate: true, flush: 'sync' },
  )

  onScopeDispose(() => {
    deactivate(entry)
  })
}
