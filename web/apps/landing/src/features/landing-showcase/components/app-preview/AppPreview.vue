<script setup lang="ts">
import { AnimatePresence, motion } from 'motion-v'
import type { Component } from 'vue'
import AppPreviewDriverSheet from '@/features/landing-showcase/components/app-preview/AppPreviewDriverSheet.vue'
import AppPreviewFareSheet from '@/features/landing-showcase/components/app-preview/AppPreviewFareSheet.vue'
import AppPreviewMap from '@/features/landing-showcase/components/app-preview/AppPreviewMap.vue'
import AppPreviewRatePage from '@/features/landing-showcase/components/app-preview/AppPreviewRatePage.vue'
import AppPreviewRideSheet from '@/features/landing-showcase/components/app-preview/AppPreviewRideSheet.vue'
import PreviewPhone from '@/features/landing-showcase/components/app-preview/PreviewPhone.vue'
import { PASSENGER_PREVIEW } from '@/features/landing-showcase/data/appPreview'

const EASE = [0.22, 1, 0.36, 1] as const

const SHEETS: Record<'fare' | 'driver' | 'ride', Component> = {
  fare: AppPreviewFareSheet,
  driver: AppPreviewDriverSheet,
  ride: AppPreviewRideSheet,
}
</script>

<template>
  <PreviewPhone v-slot="{ beat, step }" :script="PASSENGER_PREVIEW" label="App preview">
    <AppPreviewMap v-if="step.id !== 'rate'" :beat="beat.id" />

    <AnimatePresence>
      <motion.div
        v-if="step.id !== 'rate'"
        :key="step.id"
        :initial="{ y: '100%' }"
        :animate="{ y: 0 }"
        :exit="{ y: '100%', transition: { duration: 0.28, ease: 'easeIn' } }"
        :transition="{ duration: 0.55, delay: 0.12, ease: EASE }"
        class="absolute inset-x-0 bottom-0 rounded-t-[1.75rem] bg-white shadow-[0_-8px_28px_-8px_rgba(9,13,22,0.16)]"
      >
        <component :is="SHEETS[step.id]" :beat="beat.id" />
      </motion.div>
      <motion.div
        v-else
        key="rate"
        :initial="{ y: '100%' }"
        :animate="{ y: 0 }"
        :exit="{ opacity: 0, transition: { duration: 0.2 } }"
        :transition="{ duration: 0.55, ease: EASE }"
        class="absolute inset-0 bg-white"
      >
        <AppPreviewRatePage :beat="beat.id" />
      </motion.div>
    </AnimatePresence>
  </PreviewPhone>
</template>
