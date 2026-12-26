import { defineComponent, h } from 'vue'
import { config } from '@vue/test-utils'
import { afterEach, beforeEach, vi } from 'vitest'

function createMemoryStorage(): Storage {
  const entries = new Map<string, string>()
  return {
    get length() {
      return entries.size
    },
    clear() {
      entries.clear()
    },
    getItem(key: string) {
      return entries.has(key) ? (entries.get(key) ?? null) : null
    },
    key(index: number) {
      return Array.from(entries.keys())[index] ?? null
    },
    removeItem(key: string) {
      entries.delete(key)
    },
    setItem(key: string, value: string) {
      entries.set(key, String(value))
    },
  }
}

Object.defineProperty(window, 'localStorage', {
  value: createMemoryStorage(),
  writable: true,
  configurable: true,
})

const { startSessionForTesting } = await import('@/core/auth/auth-session')
const { resetNotificationStateForTesting } = await import('@/app/navigation/use-notification-state')
const { resetSharedLiveResourcesForTesting } =
  await import('@/shared/composables/use-live-resource')

const RouterLinkStub = defineComponent({
  name: 'RouterLink',
  props: {
    to: {
      type: [String, Object],
      default: '',
    },
  },
  setup(props, { slots }) {
    return () => {
      const href =
        typeof props.to === 'string'
          ? props.to
          : props.to && typeof props.to === 'object' && 'path' in props.to
            ? String(props.to.path ?? '')
            : ''
      return h('a', { href }, slots.default?.())
    }
  },
})

config.global.stubs = {
  Teleport: { template: '<div><slot /></div>' },
  AnimatePresence: { inheritAttrs: false, template: '<slot />' },
  RouterLink: RouterLinkStub,
}

const scrollToSpy = vi.fn()
Object.defineProperty(window, 'scrollTo', {
  value: scrollToSpy,
  writable: true,
  configurable: true,
})

const clipboardWriteText = vi.fn().mockResolvedValue(undefined)
Object.defineProperty(navigator, 'clipboard', {
  value: { writeText: clipboardWriteText },
  writable: true,
  configurable: true,
})

const anchorClickSpy = vi.fn()
Object.defineProperty(HTMLAnchorElement.prototype, 'click', {
  value: anchorClickSpy,
  writable: true,
  configurable: true,
})

const objectUrlCreateSpy = vi.fn(() => 'blob:mock-object-url')
const objectUrlRevokeSpy = vi.fn()
const originalCreateObjectURL = URL.createObjectURL
const originalRevokeObjectURL = URL.revokeObjectURL

beforeEach(() => {
  vi.stubGlobal(
    'fetch',
    vi.fn(
      async () => new Response(JSON.stringify({ message: 'Offline in tests.' }), { status: 503 }),
    ),
  )
  window.localStorage.clear()
  window.sessionStorage.clear()
  resetNotificationStateForTesting()
  startSessionForTesting()
  scrollToSpy.mockClear()
  anchorClickSpy.mockClear()
  objectUrlCreateSpy.mockClear()
  objectUrlRevokeSpy.mockClear()
  Object.defineProperty(URL, 'createObjectURL', {
    value: objectUrlCreateSpy,
    writable: true,
    configurable: true,
  })
  Object.defineProperty(URL, 'revokeObjectURL', {
    value: objectUrlRevokeSpy,
    writable: true,
    configurable: true,
  })
  clipboardWriteText.mockReset()
  clipboardWriteText.mockResolvedValue(undefined)
  Object.defineProperty(navigator, 'clipboard', {
    value: { writeText: clipboardWriteText },
    writable: true,
    configurable: true,
  })
})

afterEach(() => {
  resetSharedLiveResourcesForTesting()
  vi.useRealTimers()
  vi.unstubAllGlobals()
  Object.defineProperty(URL, 'createObjectURL', {
    value: originalCreateObjectURL,
    writable: true,
    configurable: true,
  })
  Object.defineProperty(URL, 'revokeObjectURL', {
    value: originalRevokeObjectURL,
    writable: true,
    configurable: true,
  })
  vi.restoreAllMocks()
})
