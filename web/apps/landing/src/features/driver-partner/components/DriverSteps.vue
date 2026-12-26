<script setup lang="ts">
import { motion, useInView } from 'motion-v'
import { ref } from 'vue'
import { DRIVER_STEPS } from '@/features/driver-partner/data/driverPartnerContent'

const EASE = [0.22, 1, 0.36, 1] as const

const route = ref<HTMLElement | null>(null)
const isInView = useInView(route, { once: true, amount: 0.5 })
</script>

<template>
  <section aria-labelledby="driver-steps" class="bg-white">
    <div class="mx-auto max-w-6xl px-5 py-16 sm:px-6 sm:py-20">
      <h2
        id="driver-steps"
        class="text-2xl font-bold tracking-[-0.03em] text-balance text-neutral-950 sm:text-3xl"
      >
        How to start
      </h2>
      <div ref="route" class="relative mt-10">
        <motion.span
          :initial="{ scaleX: 0 }"
          :animate="{ scaleX: isInView ? 1 : 0 }"
          :transition="{ duration: 1.1, ease: EASE }"
          class="absolute top-[10.5px] right-[calc(25%-1.75rem)] left-2 hidden h-[3px] origin-left bg-neutral-950 md:block"
          aria-hidden="true"
        />
        <ol class="relative grid gap-9 md:grid-cols-4 md:gap-8">
          <li
            v-for="(step, index) in DRIVER_STEPS"
            :key="step.title"
            class="relative flex gap-5 md:block"
          >
            <span
              v-if="index < DRIVER_STEPS.length - 1"
              class="absolute top-3 -bottom-12 left-[10.5px] w-[3px] bg-neutral-950 md:hidden"
              aria-hidden="true"
            />
            <span
              class="relative block size-6 shrink-0 rounded-full border-[7px] bg-white"
              :class="
                index === DRIVER_STEPS.length - 1 ? 'border-emerald-600' : 'border-neutral-950'
              "
              aria-hidden="true"
            />
            <div class="md:mt-5">
              <h3 class="text-lg leading-6 font-bold tracking-[-0.015em] text-neutral-950">
                {{ step.title }}
              </h3>
              <p class="mt-1.5 text-base leading-relaxed text-pretty text-neutral-600">
                {{ step.text }}
              </p>
            </div>
          </li>
        </ol>
      </div>
    </div>
  </section>
</template>
