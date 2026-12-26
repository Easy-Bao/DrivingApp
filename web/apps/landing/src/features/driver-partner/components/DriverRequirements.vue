<script setup lang="ts">
import { DRIVER_REQUIREMENTS } from '@/features/driver-partner/data/driverPartnerContent'
</script>

<template>
  <section
    id="requirements"
    aria-labelledby="driver-requirements"
    class="scroll-mt-16 border-y border-neutral-200 bg-neutral-50/70"
  >
    <div
      class="mx-auto grid max-w-6xl gap-x-12 gap-y-8 px-5 py-16 sm:px-6 sm:py-20 lg:grid-cols-12"
    >
      <div class="lg:col-span-4">
        <h2
          id="driver-requirements"
          class="text-2xl font-bold tracking-[-0.03em] text-balance text-neutral-950 sm:text-3xl"
        >
          What you need
        </h2>
        <p class="mt-3 text-base leading-relaxed text-pretty text-neutral-600">
          Four clear photos, taken in the driver app. Keep your license, registration and insurance
          valid while you drive.
        </p>
      </div>
      <ul class="divide-y divide-neutral-200 border-y border-neutral-200 lg:col-span-8">
        <li
          v-for="requirement in DRIVER_REQUIREMENTS"
          :key="requirement.title"
          class="grid gap-x-8 gap-y-1 py-5 sm:grid-cols-[12rem_1fr]"
        >
          <h3 class="text-base font-bold text-neutral-950">{{ requirement.title }}</h3>
          <p class="text-base text-pretty text-neutral-600">{{ requirement.text }}</p>
        </li>
      </ul>
    </div>
  </section>
</template>
