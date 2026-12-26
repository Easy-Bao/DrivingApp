<script setup lang="ts">
import AppPreviewRoute from '@/features/landing-showcase/components/app-preview/AppPreviewRoute.vue'
import { PREVIEW_TRIP, formatPreviewFare } from '@/features/landing-showcase/data/appPreview'
import type { DriverPreviewBeatId } from '@/features/landing-showcase/data/driverPreview'

defineProps<{
  beat: DriverPreviewBeatId
}>()
</script>

<template>
  <div class="px-5 pt-6 pb-6">
    <div class="flex items-center justify-between">
      <p class="text-xl font-bold tracking-[-0.01em] text-neutral-950">New ride request</p>
      <span class="relative grid size-10 place-items-center text-sm font-bold text-neutral-950">
        <svg viewBox="0 0 40 40" class="absolute inset-0 -rotate-90" fill="none">
          <circle cx="20" cy="20" r="18" stroke="#e2e8f0" stroke-width="3" />
          <circle
            cx="20"
            cy="20"
            r="18"
            stroke="#1f7a53"
            stroke-width="3"
            stroke-linecap="round"
            pathLength="1"
            class="countdown"
          />
        </svg>
        24
      </span>
    </div>

    <div class="mt-3 flex items-end justify-between">
      <div>
        <p class="text-[0.8125rem] leading-4 text-neutral-500">Fare</p>
        <p
          class="mt-1 text-[2rem] leading-9 font-bold tracking-[-0.025em] text-neutral-950 tabular-nums"
        >
          {{ formatPreviewFare(PREVIEW_TRIP.farePerPassengerPhp * PREVIEW_TRIP.passengers) }}
        </p>
      </div>
      <span class="mb-1 rounded-xl bg-neutral-100 px-3.5 py-2 text-sm font-bold text-neutral-950">
        {{ PREVIEW_TRIP.passengers }} passengers
      </span>
    </div>

    <AppPreviewRoute
      pickup-detail="300 m away"
      dropoff-detail="3.4 km · 11 min"
      class="mt-4 rounded-2xl bg-neutral-100 p-4"
    />

    <div class="mt-4 h-13">
      <div
        v-if="beat === 'waiting'"
        class="grid h-full place-items-center rounded-xl bg-neutral-100 text-[0.9375rem] font-bold text-neutral-500"
      >
        Waiting for the passenger…
      </div>
      <div v-else class="grid h-full grid-cols-[1fr_1.6fr] gap-2.5 text-[0.9375rem] font-bold">
        <span
          class="grid place-items-center rounded-xl text-neutral-950 ring-1 ring-neutral-300 ring-inset"
        >
          Decline
        </span>
        <span
          class="relative grid place-items-center rounded-xl bg-neutral-950 text-white transition-transform duration-150"
          :class="{ 'scale-[0.98]': beat === 'accept' }"
        >
          Accept ride
          <span v-if="beat === 'accept'" class="preview-tap preview-tap-light" />
        </span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.countdown {
  stroke-dasharray: 1;
  stroke-dashoffset: 0.2;
  animation: countdown 4800ms linear;
}

@keyframes countdown {
  from {
    stroke-dashoffset: 0;
  }
  to {
    stroke-dashoffset: 0.2;
  }
}

@media (prefers-reduced-motion: reduce) {
  .countdown {
    animation: none;
  }
}
</style>
