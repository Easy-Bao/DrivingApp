<script setup lang="ts">
import { computed } from 'vue'
import AppPreviewPerson from '@/features/landing-showcase/components/app-preview/AppPreviewPerson.vue'
import { PREVIEW_TRIP, formatPreviewFare } from '@/features/landing-showcase/data/appPreview'
import {
  PREVIEW_PASSENGER_NAME,
  type DriverPreviewBeatId,
} from '@/features/landing-showcase/data/driverPreview'

const props = defineProps<{
  beat: DriverPreviewBeatId
}>()

const leg = computed(() => {
  if (props.beat === 'approach') {
    return {
      title: 'Head to pickup',
      place: PREVIEW_TRIP.pickup,
      eta: '2 min',
      person: 'Your passenger',
      action: 'Slide when you arrive',
    }
  }
  if (props.beat === 'arrived') {
    return {
      title: 'Arrived at pickup',
      place: PREVIEW_TRIP.pickup,
      eta: '',
      person: 'Meet at pickup',
      action: 'Start trip',
    }
  }
  return {
    title: 'Head to destination',
    place: PREVIEW_TRIP.dropoff,
    eta: props.beat === 'leaving' ? '11 min' : '4 min',
    person: 'On board',
    action: 'Slide to complete trip',
  }
})
const isSlider = computed(() => props.beat !== 'arrived')
</script>

<template>
  <div class="px-5 pt-6 pb-6">
    <div class="flex h-10 items-center justify-between">
      <p class="text-xl font-bold tracking-[-0.01em] text-neutral-950">{{ leg.title }}</p>
      <span
        v-if="leg.eta"
        class="rounded-xl bg-neutral-950 px-3 py-1.5 text-lg font-bold text-white tabular-nums"
      >
        {{ leg.eta }}
      </span>
    </div>
    <p class="mt-1 text-sm text-neutral-500">{{ leg.place }}</p>

    <div class="mt-4 flex items-baseline justify-between border-b border-neutral-200 pb-3.5">
      <span class="text-sm text-neutral-500">Agreed fare</span>
      <span class="text-base font-bold text-neutral-950 tabular-nums">
        {{ formatPreviewFare(PREVIEW_TRIP.farePerPassengerPhp * PREVIEW_TRIP.passengers) }}
      </span>
    </div>

    <div class="mt-4 flex items-center">
      <AppPreviewPerson class="size-12" />
      <div class="ml-3 flex-1">
        <p class="text-base leading-5 font-bold text-neutral-950">{{ PREVIEW_PASSENGER_NAME }}</p>
        <p class="mt-0.5 text-[0.8125rem] leading-4 text-neutral-500">{{ leg.person }}</p>
      </div>
      <span class="grid size-12 place-items-center rounded-full bg-neutral-100 text-neutral-950">
        <svg viewBox="0 0 24 24" class="w-5" fill="none" aria-hidden="true">
          <path
            d="M4.6 16.3A8.4 8.4 0 1 1 7.9 19.4L3.6 20.4Z"
            stroke="currentColor"
            stroke-width="2"
            stroke-linejoin="round"
          />
          <path
            d="M8.4 12h.01M12 12h.01M15.6 12h.01"
            stroke="currentColor"
            stroke-width="2.4"
            stroke-linecap="round"
          />
        </svg>
      </span>
    </div>

    <div
      class="relative mt-5 grid h-14 place-items-center rounded-xl bg-neutral-950 text-[0.9375rem] font-bold text-white"
    >
      <span
        v-if="isSlider"
        class="absolute top-1.5 left-1.5 grid size-11 place-items-center rounded-lg bg-white text-neutral-950"
      >
        <svg viewBox="0 0 24 24" class="w-5" fill="none" aria-hidden="true">
          <path
            d="m7 6 6 6-6 6M13 6l6 6-6 6"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
      </span>
      {{ leg.action }}
    </div>
  </div>
</template>
