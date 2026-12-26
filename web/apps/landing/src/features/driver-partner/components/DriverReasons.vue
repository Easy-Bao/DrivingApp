<script setup lang="ts">
import { DRIVER_REASONS } from '@/features/driver-partner/data/driverPartnerContent'
</script>

<template>
  <section aria-labelledby="driver-reasons" class="bg-neutral-950 text-white">
    <div class="mx-auto max-w-6xl px-5 py-16 sm:px-6 sm:py-20">
      <h2
        id="driver-reasons"
        class="text-2xl font-bold tracking-[-0.03em] text-balance text-white sm:text-3xl"
      >
        Why drive with us
      </h2>
      <ul class="mt-9 grid gap-9 md:grid-cols-3 md:gap-10">
        <li v-for="reason in DRIVER_REASONS" :key="reason.title">
          <h3 class="text-xl font-bold tracking-[-0.02em] text-balance text-white">
            {{ reason.title }}
          </h3>
          <p class="mt-2.5 text-base leading-relaxed text-pretty text-neutral-300">
            {{ reason.text }}
          </p>
        </li>
      </ul>
    </div>
  </section>
</template>
