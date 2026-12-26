<script setup lang="ts">
import { PREVIEW_TRIP, formatPreviewFare } from '@/features/landing-showcase/data/appPreview'
import { PREVIEW_PASSENGER_NAME } from '@/features/landing-showcase/data/driverPreview'
import RollingNumber from '@/shared/components/RollingNumber.vue'
</script>

<template>
  <div class="flex h-full flex-col px-6 pt-14 pb-6">
    <div class="my-auto text-center">
      <span class="mx-auto grid size-16 place-items-center rounded-full bg-emerald-600 text-white">
        <svg viewBox="0 0 24 24" class="w-8" fill="none" aria-hidden="true">
          <path
            d="m5.5 12.5 4.5 4.5 8.5-9.5"
            stroke="currentColor"
            stroke-width="2.4"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
      </span>
      <p class="mt-5 text-2xl font-bold tracking-[-0.015em] text-neutral-950">Trip completed</p>
      <p class="mt-1.5 text-sm text-neutral-500">Collect cash from {{ PREVIEW_PASSENGER_NAME }}</p>

      <div class="mt-8 rounded-2xl bg-neutral-100 px-5 py-6">
        <p class="text-sm text-neutral-500">Cash fare to collect</p>
        <RollingNumber
          :value="formatPreviewFare(PREVIEW_TRIP.farePerPassengerPhp * PREVIEW_TRIP.passengers)"
          rolls-in
          class="mt-1.5 text-[2.75rem] leading-none font-bold tracking-[-0.03em] text-neutral-950"
        />
      </div>
    </div>

    <div
      class="grid h-13 place-items-center rounded-xl bg-neutral-950 text-[0.9375rem] font-bold text-white"
    >
      Back to dispatch
    </div>
  </div>
</template>
