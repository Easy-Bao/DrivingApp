<script setup lang="ts">
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import AppPreviewRoute from '@/features/landing-showcase/components/app-preview/AppPreviewRoute.vue'
import {
  PREVIEW_DRIVERS,
  PREVIEW_TRIP,
  formatPreviewFare,
  type PreviewBeatId,
} from '@/features/landing-showcase/data/appPreview'

defineProps<{
  beat: PreviewBeatId
}>()

const STARS = [0, 1, 2, 3, 4] as const
</script>

<template>
  <div class="flex h-full flex-col px-6 pt-14 pb-6">
    <div class="flex h-10 items-center gap-5 text-neutral-950">
      <svg viewBox="0 0 24 24" class="w-5" aria-hidden="true">
        <path d="m5 5 14 14M19 5 5 19" stroke="currentColor" stroke-width="2" />
      </svg>
      <p class="text-lg font-bold">Ride completed</p>
    </div>

    <div class="my-auto">
      <span class="mx-auto grid size-20 place-items-center rounded-full bg-neutral-100">
        <AppIllustration name="tricycle" class="w-14" />
      </span>
      <p class="mt-4 text-center text-2xl font-bold tracking-[-0.015em] text-neutral-950">
        How was your ride?
      </p>
      <p class="mt-1 text-center text-sm text-neutral-500">{{ PREVIEW_DRIVERS[0].name }}</p>

      <div class="mt-5 flex justify-center gap-5">
        <svg
          v-for="star in STARS"
          :key="star"
          viewBox="0 0 24 24"
          class="star w-9"
          :class="{ 'is-lit': beat === 'rated' }"
          :style="{ '--delay': `${star * 70}ms` }"
          aria-hidden="true"
        >
          <path
            d="m12 3.4 2.6 5.5 6 .8-4.4 4.2 1.1 6L12 17l-5.3 2.9 1.1-6L3.4 9.7l6-.8Z"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linejoin="round"
          />
        </svg>
      </div>

      <div class="mt-7 rounded-2xl bg-neutral-100 p-4">
        <AppPreviewRoute />
        <div class="mt-4 flex items-baseline justify-between border-t border-neutral-200 pt-3.5">
          <span class="text-sm text-neutral-500">Total</span>
          <span class="text-xl font-bold text-neutral-950 tabular-nums">
            {{ formatPreviewFare(PREVIEW_TRIP.farePerPassengerPhp * PREVIEW_TRIP.passengers) }}
          </span>
        </div>
      </div>
    </div>

    <div
      class="grid h-13 place-items-center rounded-xl bg-neutral-950 text-[0.9375rem] font-bold text-white"
    >
      Done
    </div>
  </div>
</template>

<style scoped>
.star {
  fill: transparent;
  color: #94a3b8;
}

.star.is-lit {
  fill: currentColor;
  color: #b57600;
  transition: color 120ms linear var(--delay);
  animation: star-lit 320ms cubic-bezier(0.22, 1, 0.36, 1) var(--delay);
}

@keyframes star-lit {
  from {
    transform: scale(0.8);
  }
  55% {
    transform: scale(1.12);
  }
  to {
    transform: scale(1);
  }
}

@media (prefers-reduced-motion: reduce) {
  .star.is-lit {
    transition: none;
    animation: none;
  }
}
</style>
