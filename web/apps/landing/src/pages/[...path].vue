<script setup lang="ts">
import { motion } from 'motion-v'
import { RouterLink } from 'vue-router'
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import LandingLayout from '@/shared/layouts/LandingLayout.vue'
</script>

<template>
  <LandingLayout>
    <section class="bg-white">
      <div
        class="mx-auto grid max-w-6xl items-center gap-14 px-5 py-16 sm:px-6 lg:min-h-[calc(100dvh-14rem)] lg:grid-cols-12 lg:gap-12"
      >
        <div class="lg:col-span-5">
          <h1
            class="text-4xl leading-[1.06] font-bold tracking-[-0.035em] text-neutral-950 sm:text-5xl"
          >
            This road is closed.
          </h1>
          <p class="mt-5 max-w-sm text-base leading-relaxed text-neutral-500 sm:text-[1.0625rem]">
            We can’t find that page. It may have moved, or the link has a typo.
          </p>
          <div class="mt-8 flex flex-wrap gap-3">
            <RouterLink
              to="/"
              class="inline-flex min-h-12 items-center rounded-full bg-neutral-950 px-6 text-sm font-bold text-white transition-[background-color,scale] duration-150 hover:bg-neutral-800 active:scale-[0.98]"
            >
              Back Home
            </RouterLink>
            <RouterLink
              to="/help"
              class="inline-flex min-h-12 items-center rounded-full border border-neutral-200 px-6 text-sm font-bold text-neutral-950 transition-[background-color,border-color,scale] duration-150 hover:border-neutral-300 hover:bg-neutral-50 active:scale-[0.98]"
            >
              Get Help
            </RouterLink>
          </div>
        </div>

        <motion.div
          :initial="{ y: -28, rotate: -4 }"
          :animate="{ y: 0, rotate: 0 }"
          :transition="{ type: 'spring', stiffness: 260, damping: 14, delay: 0.1 }"
          class="mx-auto w-full max-w-60 origin-bottom-left sm:max-w-72 lg:col-span-7 lg:max-w-96"
        >
          <AppIllustration name="roadClosed" class="w-full" />
        </motion.div>
      </div>
    </section>
  </LandingLayout>
</template>
