<script setup lang="ts">
import { computed, onBeforeUnmount, ref } from 'vue'
import { RouterView, useRoute, useRouter } from 'vue-router'
import { AnimatePresence, MotionConfig, motion } from 'motion-v'
import ConsoleLayout from '@/app/layouts/ConsoleLayout.vue'

interface RouteTransitionTarget {
  meta?: Record<string, unknown>
  name?: unknown
  path?: string
  params?: Record<string, unknown>
}

const currentRoute = useRoute()
const router = useRouter()
const transitionDirection = ref<-1 | 0 | 1>(0)

function isDetailRoute(route: RouteTransitionTarget): boolean {
  return route.meta?.isDetail === true || Boolean(route.params?.id)
}

function normalizeRoutePath(rawPath?: string): string {
  return ((rawPath || '').split('?')[0] ?? '').replace(/\/+$/, '')
}

const unregisterTransitionGuard = router.beforeEach((to, from) => {
  const destinationIsDetail = isDetailRoute(to)
  const originIsDetail = isDetailRoute(from)
  const destinationPath = normalizeRoutePath(to.path)
  const originPath = normalizeRoutePath(from.path)

  if (destinationIsDetail && !originIsDetail) {
    transitionDirection.value = 1
  } else if (!destinationIsDetail && originIsDetail && originPath.startsWith(destinationPath)) {
    transitionDirection.value = -1
  } else {
    transitionDirection.value = 0
  }
})

const routeInitial = computed(() =>
  transitionDirection.value === 0 ? false : { opacity: 0, x: transitionDirection.value * 12 },
)
const routeExit = computed(() =>
  transitionDirection.value === 0
    ? { opacity: 1 }
    : { opacity: 0, x: transitionDirection.value * -12 },
)
const routeTransition = computed(() =>
  transitionDirection.value === 0
    ? { duration: 0 }
    : { duration: 0.2, ease: [0.23, 1, 0.32, 1] as const },
)

onBeforeUnmount(() => {
  if (typeof unregisterTransitionGuard === 'function') {
    unregisterTransitionGuard()
  }
})
</script>

<template>
  <MotionConfig reduced-motion="user">
    <RouterView v-if="currentRoute.meta?.hideChrome === true" v-slot="{ Component, route }">
      <component :is="Component" :key="route.path" />
    </RouterView>
    <ConsoleLayout v-else>
      <RouterView v-slot="{ Component, route }">
        <AnimatePresence mode="wait">
          <motion.div
            :key="route.path"
            data-test="route-transition"
            :data-direction="String(transitionDirection)"
            :initial="routeInitial"
            :animate="{ opacity: 1, x: 0 }"
            :exit="routeExit"
            :transition="routeTransition"
          >
            <component :is="Component" />
          </motion.div>
        </AnimatePresence>
      </RouterView>
    </ConsoleLayout>
  </MotionConfig>
</template>
