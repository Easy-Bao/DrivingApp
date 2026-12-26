<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { Icon } from '@iconify/vue'
import { AnimatePresence, motion } from 'motion-v'
import CommandPalette from '@/app/command/CommandPalette.vue'
import { getCommandShortcutLabel } from '@/app/command/command-search'
import NotificationCenter from '@/app/layouts/NotificationCenter.vue'
import Sidebar from '@/app/layouts/Sidebar.vue'
import { resolveBreadcrumbs } from '@/app/navigation/breadcrumbs'
import { useEscapeKey } from '@/shared'

const route = useRoute()
const mobileNavOpen = ref(false)
const commandPaletteOpen = ref(false)
const commandShortcutLabel = getCommandShortcutLabel(
  typeof navigator === 'undefined' ? '' : navigator.userAgent,
)

watch(
  () => route.path,
  () => {
    mobileNavOpen.value = false
  },
)

useEscapeKey(mobileNavOpen, () => {
  mobileNavOpen.value = false
})

const breadcrumbs = computed(() =>
  resolveBreadcrumbs(route.path, route.params as Record<string, unknown>),
)
</script>

<template>
  <div
    class="h-dvh bg-neutral-50 flex overflow-hidden pe-[env(safe-area-inset-right)] font-sans text-neutral-900"
  >
    <a
      href="#main-content"
      class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:start-2 focus:z-[100] focus:px-3 focus:py-2 focus:rounded-lg focus:bg-neutral-900 focus:text-white focus:text-xs focus:font-semibold"
    >
      Skip to main content
    </a>

    <AnimatePresence>
      <motion.div
        v-if="mobileNavOpen"
        key="mobile-nav-backdrop"
        :initial="{ opacity: 0 }"
        :animate="{ opacity: 1 }"
        :exit="{ opacity: 0 }"
        :transition="{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }"
        class="fixed inset-0 z-30 bg-neutral-950/40 lg:hidden"
        aria-hidden="true"
        @click="mobileNavOpen = false"
      />
    </AnimatePresence>

    <Sidebar :mobile-open="mobileNavOpen" @close-mobile="mobileNavOpen = false" />

    <CommandPalette v-model:open="commandPaletteOpen" />

    <div class="flex-1 flex flex-col min-w-0 h-full overflow-hidden">
      <header
        class="relative z-20 min-h-14 pt-[env(safe-area-inset-top)] border-b border-neutral-200/80 bg-white/85 backdrop-blur-md page-gutter flex items-center gap-2.5 sm:gap-3 shrink-0"
      >
        <button
          type="button"
          class="lg:hidden size-9 rounded-lg flex items-center justify-center border border-neutral-200 bg-white text-neutral-700 hover:bg-neutral-50 shadow-xs press cursor-pointer shrink-0"
          aria-label="Open navigation menu"
          @click="mobileNavOpen = true"
        >
          <Icon icon="lucide:menu" class="text-base" aria-hidden="true" />
        </button>

        <nav
          aria-label="Breadcrumb"
          class="flex items-center gap-1 sm:gap-1.5 text-[13px] min-w-0 flex-1 truncate"
        >
          <RouterLink
            to="/dashboard/overview"
            class="size-7 flex items-center justify-center rounded-md text-neutral-400 hover:text-neutral-900 hover:bg-neutral-100 transition-colors shrink-0"
            title="Overview"
            aria-label="Overview"
          >
            <Icon icon="lucide:house" class="text-sm" aria-hidden="true" />
          </RouterLink>

          <template v-for="(crumb, index) in breadcrumbs" :key="crumb.label + index">
            <Icon
              icon="lucide:chevron-right"
              class="text-xs text-neutral-300 shrink-0 rtl:-scale-x-100"
              :class="index < breadcrumbs.length - 1 ? 'hidden sm:block' : ''"
              aria-hidden="true"
            />
            <RouterLink
              v-if="crumb.to && index < breadcrumbs.length - 1"
              :to="crumb.to"
              class="hidden sm:inline px-1 rounded-md font-medium text-neutral-500 hover:text-neutral-900 transition-colors truncate"
            >
              {{ crumb.label }}
            </RouterLink>
            <span v-else class="px-1 font-semibold text-neutral-900 truncate" aria-current="page">
              {{ crumb.label }}
            </span>
          </template>
        </nav>

        <div class="flex items-center gap-1.5 sm:gap-2 shrink-0">
          <button
            type="button"
            class="hidden md:flex h-8 w-60 items-center gap-2 ps-2.5 pe-1.5 rounded-lg border border-neutral-200 bg-white text-xs text-neutral-400 shadow-xs hover:border-neutral-300 hover:text-neutral-600 transition-colors cursor-pointer"
            aria-haspopup="dialog"
            aria-keyshortcuts="Meta+K Control+K"
            @click="commandPaletteOpen = true"
          >
            <Icon icon="lucide:search" class="text-sm shrink-0" aria-hidden="true" />
            <span class="flex-1 text-start">Search pages</span>
            <kbd
              class="rounded-md border border-neutral-200 bg-neutral-50 px-1.5 py-0.5 font-sans text-[10px] font-medium text-neutral-500"
            >
              {{ commandShortcutLabel }}
            </kbd>
          </button>
          <button
            type="button"
            class="md:hidden size-9 flex items-center justify-center rounded-lg text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900 transition-colors cursor-pointer"
            aria-label="Search pages"
            aria-haspopup="dialog"
            aria-keyshortcuts="Meta+K Control+K"
            @click="commandPaletteOpen = true"
          >
            <Icon icon="lucide:search" class="text-base" aria-hidden="true" />
          </button>
          <NotificationCenter />
          <slot name="actions" />
        </div>
      </header>

      <main
        id="main-content"
        tabindex="-1"
        class="flex-1 min-w-0 overflow-y-auto overflow-x-hidden page-gutter pt-4 sm:pt-6 pb-[calc(1.5rem+env(safe-area-inset-bottom))] scroll-py-4 bg-neutral-50 focus:outline-none"
      >
        <div class="mx-auto w-full max-w-[96rem]">
          <slot />
        </div>
      </main>
    </div>
  </div>
</template>
