import {
  effectScope,
  getCurrentScope,
  onScopeDispose,
  ref,
  shallowRef,
  watch,
  type EffectScope,
  type Ref,
  type WatchSource,
} from 'vue'
import { useDocumentVisibility, useIntervalFn } from '@vueuse/core'
import { describeError } from '@/shared/utils/errors'

export interface LiveResourceOptions {
  intervalMs?: number
  deps?: WatchSource[]
  fallbackError?: string
}

export interface LiveResource<T> {
  data: Ref<T | null>
  loading: Ref<boolean>
  error: Ref<string | null>
  updatedAt: Ref<Date | null>
  refresh: () => Promise<void>
}

export function useLiveResource<T>(
  load: () => Promise<T>,
  options: LiveResourceOptions = {},
): LiveResource<T> {
  const data = shallowRef<T | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)
  const updatedAt = ref<Date | null>(null)
  const fallback = options.fallbackError ?? 'Unable to load the latest data.'
  let requestId = 0
  let disposed = false

  async function refresh(): Promise<void> {
    const current = ++requestId
    loading.value = true
    try {
      const next = await load()
      if (disposed || current !== requestId) return
      data.value = next
      error.value = null
      updatedAt.value = new Date()
    } catch (cause) {
      if (disposed || current !== requestId) return
      error.value = describeError(cause, fallback)
    } finally {
      if (!disposed && current === requestId) loading.value = false
    }
  }

  if (options.intervalMs && options.intervalMs > 0) {
    const visibility = useDocumentVisibility()
    useIntervalFn(() => {
      if (visibility.value !== 'hidden') void refresh()
    }, options.intervalMs)
    watch(visibility, (state, previous) => {
      if (state === 'visible' && previous === 'hidden') void refresh()
    })
  }

  if (options.deps && options.deps.length > 0) {
    watch(options.deps, () => void refresh())
  }

  onScopeDispose(() => {
    disposed = true
  })

  void refresh()

  return { data, loading, error, updatedAt, refresh }
}

interface SharedEntry {
  resource: LiveResource<unknown>
  scope: EffectScope
  subscribers: number
}

const sharedResources = new Map<string, SharedEntry>()

export function useSharedLiveResource<T>(
  key: string,
  load: () => Promise<T>,
  options: LiveResourceOptions = {},
): LiveResource<T> {
  let entry = sharedResources.get(key)
  if (!entry) {
    const scope = effectScope(true)
    const resource = scope.run(() => useLiveResource(load, options))!
    entry = { resource: resource as LiveResource<unknown>, scope, subscribers: 0 }
    sharedResources.set(key, entry)
  }
  const current = entry
  current.subscribers += 1
  if (getCurrentScope()) {
    onScopeDispose(() => {
      current.subscribers -= 1
      if (current.subscribers <= 0 && sharedResources.get(key) === current) {
        current.scope.stop()
        sharedResources.delete(key)
      }
    })
  }
  return current.resource as LiveResource<T>
}

export async function refreshSharedLiveResources(keys: readonly string[]): Promise<void> {
  const tasks: Promise<void>[] = []
  for (const key of keys) {
    const entry = sharedResources.get(key)
    if (entry) tasks.push(entry.resource.refresh())
  }
  await Promise.all(tasks)
}

export function resetSharedLiveResourcesForTesting(): void {
  for (const entry of sharedResources.values()) entry.scope.stop()
  sharedResources.clear()
}
