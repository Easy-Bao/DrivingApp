<script setup lang="ts">
import { DRIVER_APP_BENEFITS } from '@/features/driver-partner/data/driverPartnerContent'
</script>

<template>
  <section aria-labelledby="driver-benefits" class="bg-white">
    <div
      class="mx-auto grid max-w-6xl gap-x-12 gap-y-9 px-5 py-16 sm:px-6 sm:py-20 lg:grid-cols-12"
    >
      <h2
        id="driver-benefits"
        class="text-2xl font-bold tracking-[-0.03em] text-balance text-neutral-950 sm:text-3xl lg:col-span-4"
      >
        One app for your whole day
      </h2>
      <ul class="grid gap-x-10 gap-y-9 sm:grid-cols-2 lg:col-span-8">
        <li v-for="benefit in DRIVER_APP_BENEFITS" :key="benefit.title">
          <h3 class="text-lg font-bold tracking-[-0.015em] text-neutral-950">
            {{ benefit.title }}
          </h3>
          <p class="mt-1.5 text-base leading-relaxed text-pretty text-neutral-600">
            {{ benefit.text }}
          </p>
        </li>
      </ul>
    </div>
  </section>
</template>
