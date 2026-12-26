<script setup lang="ts">
import { AnimatePresence, motion } from 'motion-v'
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import BrandLogo from '@/shared/components/BrandLogo.vue'

interface NavLinkItem {
  label: string
  note: string
  to: '/' | '/drive' | '/help'
}

const NAV_LINKS: NavLinkItem[] = [
  { label: 'Ride', note: 'Fares and vehicles in Pagadian', to: '/' },
  { label: 'Drive', note: 'Earn with your own vehicle', to: '/drive' },
  { label: 'Help', note: 'Answers for passengers and drivers', to: '/help' },
]

const EASE = [0.22, 1, 0.36, 1] as const
const ROUTE_SPRING = { type: 'spring', stiffness: 420, damping: 38 } as const

const route = useRoute()
const header = ref<HTMLElement | null>(null)
const menuButton = ref<HTMLButtonElement | null>(null)
const isMenuOpen = ref(false)
const isScrolled = ref(false)

const isActiveLink = (path: string) => route?.path === path

function closeMenu() {
  isMenuOpen.value = false
}

function handleScroll() {
  isScrolled.value = window.scrollY > 8
}

function handleKeyDown(event: KeyboardEvent) {
  if (event.key !== 'Escape' || !isMenuOpen.value) return
  closeMenu()
  menuButton.value?.focus()
}

function handleFocusOut(event: FocusEvent) {
  const next = event.relatedTarget
  if (next instanceof Node && !header.value?.contains(next)) closeMenu()
}

watch(() => route?.fullPath, closeMenu)

onMounted(() => {
  handleScroll()
  window.addEventListener('scroll', handleScroll, { passive: true })
  window.addEventListener('keydown', handleKeyDown)
})

onBeforeUnmount(() => {
  window.removeEventListener('scroll', handleScroll)
  window.removeEventListener('keydown', handleKeyDown)
})
</script>

<template>
  <header
    ref="header"
    class="sticky top-0 z-40 w-full border-b transition-[background-color,border-color] duration-200"
    :class="
      isMenuOpen || isScrolled ? 'border-neutral-200 bg-white' : 'border-transparent bg-white/0'
    "
    @focusout="handleFocusOut"
  >
    <div class="mx-auto flex h-16 max-w-6xl items-center px-5 sm:px-6 md:h-[4.5rem]">
      <RouterLink to="/" aria-label="RideCo home" class="rounded-md">
        <BrandLogo />
      </RouterLink>

      <nav aria-label="Main navigation" class="ml-12 hidden items-center gap-9 md:flex">
        <RouterLink
          v-for="item in NAV_LINKS"
          :key="item.to"
          :to="item.to"
          class="relative rounded-sm py-3 text-[0.9375rem] transition-colors duration-150"
          :class="
            isActiveLink(item.to)
              ? 'font-bold text-neutral-950'
              : 'text-neutral-500 hover:text-neutral-950'
          "
        >
          <span class="block">{{ item.label }}</span>
          <span class="invisible block h-0 overflow-hidden font-bold" aria-hidden="true">
            {{ item.label }}
          </span>
          <span
            v-if="isActiveLink(item.to)"
            class="absolute inset-x-0 bottom-1 flex h-[7px] items-center"
            aria-hidden="true"
          >
            <motion.span
              layout-id="nav-route-line"
              :transition="ROUTE_SPRING"
              class="absolute inset-x-[3px] h-[2.5px] bg-neutral-950"
            />
            <motion.span
              layout-id="nav-route-start"
              :transition="ROUTE_SPRING"
              class="absolute left-0 size-[7px] rounded-full border-2 border-neutral-950 bg-white"
            />
            <motion.span
              layout-id="nav-route-end"
              :transition="ROUTE_SPRING"
              class="absolute right-0 size-[7px] rounded-full bg-emerald-600"
            />
          </span>
        </RouterLink>
      </nav>

      <RouterLink
        to="/download"
        class="ml-auto inline-flex h-10 items-center rounded-full bg-neutral-950 px-4 text-[0.8125rem] font-bold text-white transition-[background-color,scale] duration-150 hover:bg-neutral-800 active:scale-[0.98] max-[359px]:hidden md:h-11 md:px-5 md:text-sm"
      >
        Download App
      </RouterLink>

      <button
        ref="menuButton"
        type="button"
        class="-mr-2.5 ml-1.5 grid size-11 place-items-center rounded-full text-neutral-950 max-[359px]:ml-auto md:hidden"
        :aria-expanded="isMenuOpen"
        aria-controls="site-menu"
        aria-label="Menu"
        @click="isMenuOpen = !isMenuOpen"
      >
        <span class="relative block h-4 w-[22px]" aria-hidden="true">
          <motion.span
            class="absolute top-[7px] left-0 h-0.5 w-full rounded-full bg-current"
            :initial="false"
            :animate="isMenuOpen ? { y: 0, rotate: 45 } : { y: -4, rotate: 0 }"
            :transition="{ duration: 0.22, ease: EASE }"
          />
          <motion.span
            class="absolute top-[7px] left-0 h-0.5 w-full rounded-full bg-current"
            :initial="false"
            :animate="isMenuOpen ? { y: 0, rotate: -45 } : { y: 4, rotate: 0 }"
            :transition="{ duration: 0.22, ease: EASE }"
          />
        </span>
      </button>
    </div>

    <AnimatePresence>
      <motion.div
        v-if="isMenuOpen"
        key="site-menu-backdrop"
        :initial="{ opacity: 0 }"
        :animate="{ opacity: 1 }"
        :exit="{ opacity: 0 }"
        :transition="{ duration: 0.2 }"
        class="absolute inset-x-0 top-full h-dvh bg-neutral-950/35 md:hidden"
        aria-hidden="true"
        @click="closeMenu"
      />
      <motion.nav
        v-if="isMenuOpen"
        id="site-menu"
        key="site-menu"
        aria-label="Site menu"
        :initial="{ opacity: 0, y: -10 }"
        :animate="{ opacity: 1, y: 0 }"
        :exit="{ opacity: 0, y: -10, transition: { duration: 0.14 } }"
        :transition="{ duration: 0.24, ease: EASE }"
        class="absolute inset-x-0 top-full rounded-b-3xl bg-white px-5 pt-2 pb-6 md:hidden"
      >
        <div class="relative">
          <motion.span
            class="absolute top-9 bottom-9 left-[10.5px] w-[3px] origin-top bg-neutral-950"
            :initial="{ scaleY: 0 }"
            :animate="{ scaleY: 1 }"
            :transition="{ duration: 0.45, delay: 0.08, ease: EASE }"
            aria-hidden="true"
          />
          <RouterLink
            v-for="item in NAV_LINKS"
            :key="item.to"
            :to="item.to"
            class="relative flex min-h-[4.5rem] items-center gap-5 rounded-lg"
            @click="closeMenu"
          >
            <span class="grid w-6 shrink-0 place-items-center" aria-hidden="true">
              <span
                class="rounded-full border-neutral-950"
                :class="
                  isActiveLink(item.to)
                    ? 'size-6 border-[7px] bg-white'
                    : 'size-4 border-[3px] bg-white'
                "
              />
            </span>
            <span>
              <span
                class="block text-xl leading-6 tracking-[-0.015em] text-neutral-950"
                :class="{ 'font-bold': isActiveLink(item.to) }"
              >
                {{ item.label }}
              </span>
              <span class="mt-0.5 block text-sm text-neutral-500">{{ item.note }}</span>
            </span>
          </RouterLink>
          <RouterLink
            to="/download"
            class="relative flex min-h-[4.5rem] items-center gap-5 rounded-lg"
            @click="closeMenu"
          >
            <span
              class="size-6 shrink-0 rounded-full border-[7px] border-emerald-600 bg-white"
              aria-hidden="true"
            />
            <span>
              <span
                class="block text-xl leading-6 tracking-[-0.015em] text-neutral-950"
                :class="{ 'font-bold': isActiveLink('/download') }"
              >
                Download App
              </span>
              <span class="mt-0.5 block text-sm text-neutral-500">Android and iOS</span>
            </span>
          </RouterLink>
        </div>
      </motion.nav>
    </AnimatePresence>
  </header>
</template>
