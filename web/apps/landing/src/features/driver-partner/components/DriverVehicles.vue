<script setup lang="ts">
import { motion, useInView } from 'motion-v'
import { ref } from 'vue'
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import { DRIVER_VEHICLES } from '@/features/driver-partner/data/driverPartnerContent'

const EASE = [0.22, 1, 0.36, 1] as const

const list = ref<HTMLElement | null>(null)
const isInView = useInView(list, { once: true, amount: 0.3 })
</script>

<template>
  <section aria-labelledby="driver-vehicles" class="bg-white">
    <div class="mx-auto max-w-6xl px-5 py-16 sm:px-6 sm:py-20">
      <h2
        id="driver-vehicles"
        class="text-2xl font-bold tracking-[-0.03em] text-balance text-neutral-950 sm:text-3xl"
      >
        Drive what you have
      </h2>
      <p class="mt-3 text-base text-pretty text-neutral-600">
        Both can carry up to 5 passengers at a time.
      </p>
      <ul ref="list" class="mt-9 grid gap-5 md:grid-cols-2">
        <li
          v-for="(vehicle, index) in DRIVER_VEHICLES"
          :key="vehicle.title"
          class="overflow-hidden rounded-3xl bg-neutral-100 px-6 pt-10 pb-7 sm:px-8"
        >
          <motion.div
            :initial="{ x: '45%' }"
            :animate="{ x: isInView ? '0%' : '45%' }"
            :transition="{ duration: 1.1, delay: index * 0.12, ease: EASE }"
          >
            <AppIllustration :name="vehicle.illustration" class="mx-auto h-44 w-full sm:h-56" />
          </motion.div>
          <h3 class="mt-8 text-xl font-bold tracking-[-0.02em] text-neutral-950">
            {{ vehicle.title }}
          </h3>
          <p class="mt-1.5 text-base text-neutral-600">{{ vehicle.text }}</p>
        </li>
      </ul>
    </div>
  </section>
</template>
