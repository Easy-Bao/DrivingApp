<script setup lang="ts">
import { MotionConfig, motion } from 'motion-v'
import SiteFooter from '@/shared/components/SiteFooter.vue'
import SiteHeader from '@/shared/components/SiteHeader.vue'
</script>

<template>
  <MotionConfig reduced-motion="user">
    <div class="flex min-h-screen flex-col bg-white text-neutral-950 font-sans antialiased">
      <a
        href="#main-content"
        class="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-full focus:bg-neutral-950 focus:px-4 focus:py-2 focus:text-sm focus:font-semibold focus:text-white focus:shadow-lg"
      >
        Skip to content
      </a>

      <SiteHeader />

      <motion.main
        id="main-content"
        tabindex="-1"
        :initial="{ opacity: 0 }"
        :animate="{ opacity: 1 }"
        :transition="{ duration: 0.24, ease: [0.22, 1, 0.36, 1] }"
        class="flex-1 focus:outline-none"
      >
        <slot />
      </motion.main>

      <SiteFooter />
    </div>
  </MotionConfig>
</template>
