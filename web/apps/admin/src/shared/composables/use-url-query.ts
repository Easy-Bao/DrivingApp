import { inject, ref, watch, type Ref } from 'vue'
import * as vueRouter from 'vue-router'

function readQueryString(value: unknown): string {
  if (Array.isArray(value)) return typeof value[0] === 'string' ? value[0] : ''
  return typeof value === 'string' ? value : ''
}

function tryInject<T>(key: unknown): T | null {
  if (!key) return null
  try {
    return inject(key as Parameters<typeof inject>[0], null) as T | null
  } catch {
    return null
  }
}

function resolveRouterKeys(): { routeKey: unknown; routerKey: unknown } {
  try {
    return {
      routeKey: vueRouter.routeLocationKey,
      routerKey: vueRouter.routerKey,
    }
  } catch {
    return { routeKey: null, routerKey: null }
  }
}

export function useUrlQuery(key: string, defaultValue: string): Ref<string>
export function useUrlQuery<T extends string>(
  key: string,
  defaultValue: T,
  parse: (raw: string) => T,
): Ref<T>
export function useUrlQuery<T extends string>(
  key: string,
  defaultValue: T,
  parse?: (raw: string) => T,
): Ref<T> {
  const { routeKey, routerKey } = resolveRouterKeys()
  const route = tryInject<ReturnType<typeof vueRouter.useRoute>>(routeKey)
  const router = tryInject<ReturnType<typeof vueRouter.useRouter>>(routerKey)

  const decode = (value: unknown): T => {
    const raw = readQueryString(value)
    if (!raw) return defaultValue
    return parse ? parse(raw) : (raw as T)
  }

  const state = ref(decode(route?.query[key])) as Ref<T>

  if (route) {
    watch(
      () => route.query[key],
      (next) => {
        const decoded = decode(next)
        if (decoded !== state.value) state.value = decoded
      },
    )

    if (router) {
      watch(state, (next) => {
        const current = readQueryString(route.query[key])
        const target = next === defaultValue ? '' : next
        if (current === target) return

        const query = { ...route.query }
        if (target) {
          query[key] = target
        } else {
          delete query[key]
        }
        void router.replace({ query }).catch(() => undefined)
      })
    }
  }

  return state
}
