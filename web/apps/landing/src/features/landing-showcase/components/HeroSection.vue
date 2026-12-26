<script setup lang="ts">
import { motion } from 'motion-v'
import { RouterLink } from 'vue-router'
import AppPreview from '@/features/landing-showcase/components/app-preview/AppPreview.vue'

const EASE = [0.22, 1, 0.36, 1] as const
</script>

<template>
  <section class="relative overflow-hidden border-b border-neutral-200/70 bg-white">
    <div
      class="pointer-events-none absolute inset-x-0 top-0 h-[34rem] bg-[radial-gradient(ellipse_75%_55%_at_70%_-10%,rgba(9,13,22,0.04),transparent_70%)]"
      aria-hidden="true"
    />

    <div
      class="relative mx-auto grid max-w-6xl items-center gap-14 px-5 py-16 sm:px-6 sm:py-22 lg:grid-cols-12 lg:gap-12 lg:py-10"
    >
      <div class="lg:col-span-7">
        <motion.p
          :initial="{ opacity: 0, y: 10 }"
          :animate="{ opacity: 1, y: 0 }"
          :transition="{ duration: 0.45, ease: EASE }"
          class="text-[11px] font-bold tracking-[0.14em] text-neutral-400 uppercase"
        >
          Pagadian City
        </motion.p>

        <motion.h1
          :initial="{ opacity: 0, y: 14 }"
          :animate="{ opacity: 1, y: 0 }"
          :transition="{ duration: 0.55, delay: 0.06, ease: EASE }"
          class="mt-4 max-w-xl text-4xl leading-[1.06] font-bold tracking-[-0.035em] text-neutral-950 sm:text-5xl lg:text-[3.5rem]"
        >
          Rides around Pagadian, made easy.
        </motion.h1>

        <motion.p
          :initial="{ opacity: 0, y: 14 }"
          :animate="{ opacity: 1, y: 0 }"
          :transition="{ duration: 0.55, delay: 0.12, ease: EASE }"
          class="mt-5 max-w-md text-base leading-relaxed text-neutral-500 sm:text-[1.0625rem]"
        >
          Book a Taxicle in seconds. See the fare first, pick your driver, and pay in cash.
        </motion.p>

        <motion.div
          :initial="{ opacity: 0, y: 14 }"
          :animate="{ opacity: 1, y: 0 }"
          :transition="{ duration: 0.55, delay: 0.18, ease: EASE }"
          class="mt-8 flex flex-wrap items-center gap-3"
        >
          <RouterLink
            to="/download"
            class="inline-flex min-h-12 items-center rounded-full bg-neutral-950 px-6 py-3 text-sm font-semibold text-white shadow-[0_8px_20px_-8px_rgba(9,13,22,0.45)] transition-all duration-150 hover:bg-neutral-800 active:scale-[0.98]"
          >
            Download App
          </RouterLink>

          <RouterLink
            to="/drive"
            class="inline-flex min-h-12 items-center rounded-full border border-neutral-200/90 bg-white px-6 py-3 text-sm font-semibold text-neutral-900 shadow-[0_1px_2px_rgba(0,0,0,0.03)] transition-all duration-150 hover:border-neutral-300 hover:bg-neutral-50 active:scale-[0.98]"
          >
            Become a Driver
          </RouterLink>
        </motion.div>

        <motion.div
          :initial="{ opacity: 0 }"
          :animate="{ opacity: 1 }"
          :transition="{ duration: 0.55, delay: 0.26, ease: EASE }"
          class="mt-8 flex flex-wrap items-center gap-x-4 gap-y-2 border-t border-neutral-200/70 pt-6 text-xs text-neutral-500"
        >
          <span>Free for passengers</span>
          <span class="h-1 w-1 rounded-full bg-neutral-300" aria-hidden="true" />
          <span>Upfront PHP fares</span>
          <span class="h-1 w-1 rounded-full bg-neutral-300" aria-hidden="true" />
          <span>Android and iOS</span>
        </motion.div>
      </div>

      <motion.div
        :initial="{ opacity: 0, y: 22 }"
        :animate="{ opacity: 1, y: 0 }"
        :transition="{ duration: 0.65, delay: 0.14, ease: EASE }"
        class="flex justify-center lg:col-span-5 lg:justify-end"
      >
        <AppPreview />
      </motion.div>
    </div>
  </section>
</template>
