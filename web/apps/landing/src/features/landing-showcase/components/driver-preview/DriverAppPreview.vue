<script setup lang="ts">
import { AnimatePresence, motion } from 'motion-v'
import AppPreviewMap from '@/features/landing-showcase/components/app-preview/AppPreviewMap.vue'
import PreviewPhone from '@/features/landing-showcase/components/app-preview/PreviewPhone.vue'
import DriverPaidPage from '@/features/landing-showcase/components/driver-preview/DriverPaidPage.vue'
import DriverRequestSheet from '@/features/landing-showcase/components/driver-preview/DriverRequestSheet.vue'
import DriverTripSheet from '@/features/landing-showcase/components/driver-preview/DriverTripSheet.vue'
import { DRIVER_PREVIEW } from '@/features/landing-showcase/data/driverPreview'

const EASE = [0.22, 1, 0.36, 1] as const
</script>

<template>
  <PreviewPhone v-slot="{ beat, step }" :script="DRIVER_PREVIEW" label="Driver app preview">
    <AppPreviewMap v-if="step.id !== 'paid'" :beat="beat.id" is-driver-view />
    <AnimatePresence>
      <motion.div
        v-if="step.id !== 'paid'"
        :key="step.id"
        :initial="{ y: '100%' }"
        :animate="{ y: 0 }"
        :exit="{ y: '100%', transition: { duration: 0.28, ease: 'easeIn' } }"
        :transition="{ duration: 0.55, delay: 0.12, ease: EASE }"
        class="absolute inset-x-0 bottom-0 rounded-t-[1.75rem] bg-white shadow-[0_-8px_28px_-8px_rgba(9,13,22,0.16)]"
      >
        <DriverRequestSheet v-if="step.id === 'request'" :beat="beat.id" />
        <DriverTripSheet v-else :beat="beat.id" />
      </motion.div>
      <motion.div
        v-else
        key="paid"
        :initial="{ y: '100%' }"
        :animate="{ y: 0 }"
        :exit="{ opacity: 0, transition: { duration: 0.2 } }"
        :transition="{ duration: 0.55, ease: EASE }"
        class="absolute inset-0 bg-white"
      >
        <DriverPaidPage />
      </motion.div>
    </AnimatePresence>
  </PreviewPhone>
</template>
