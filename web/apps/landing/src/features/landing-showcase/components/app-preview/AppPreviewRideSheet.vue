<script setup lang="ts">
import { computed } from 'vue'
import AppPreviewPerson from '@/features/landing-showcase/components/app-preview/AppPreviewPerson.vue'
import {
  PREVIEW_DRIVERS,
  PREVIEW_TRIP,
  formatPreviewFare,
  type PreviewBeatId,
} from '@/features/landing-showcase/data/appPreview'

const props = defineProps<{
  beat: PreviewBeatId
}>()

const status = computed(() => {
  if (props.beat === 'approach') {
    return { title: 'Driver is on the way', place: PREVIEW_TRIP.pickup, eta: '2 min', badge: '' }
  }
  if (props.beat === 'arrived') {
    return {
      title: 'Meet your driver',
      place: PREVIEW_TRIP.pickup,
      eta: '',
      badge: 'Driver arrived',
    }
  }
  return {
    title: 'On your trip',
    place: PREVIEW_TRIP.dropoff,
    eta: props.beat === 'leaving' ? '11 min' : '4 min',
    badge: 'Trip in progress',
  }
})
</script>

<template>
  <div class="px-5 pt-6 pb-7">
    <div
      class="grid transition-[grid-template-rows,opacity] duration-300 ease-out motion-reduce:transition-none"
      :class="status.badge ? 'grid-rows-[1fr] opacity-100' : 'grid-rows-[0fr] opacity-0'"
    >
      <div class="overflow-hidden">
        <span
          class="mb-2.5 inline-block rounded-full px-3 py-1 text-xs"
          :class="
            beat === 'arrived' ? 'bg-emerald-50 text-emerald-700' : 'bg-[#e8f1fd] text-[#1e4378]'
          "
        >
          {{ status.badge }}
        </span>
      </div>
    </div>

    <div class="flex h-10 items-center justify-between">
      <p class="text-xl font-bold tracking-[-0.01em] text-neutral-950">{{ status.title }}</p>
      <span
        v-if="status.eta"
        class="rounded-xl bg-neutral-950 px-3 py-1.5 text-lg font-bold text-white tabular-nums"
      >
        {{ status.eta }}
      </span>
    </div>
    <p class="mt-1 text-sm text-neutral-500">{{ status.place }}</p>

    <div class="mt-4 flex items-baseline justify-between border-b border-neutral-200 pb-3.5">
      <span class="text-sm text-neutral-500">Agreed fare</span>
      <span class="text-base font-bold text-neutral-950 tabular-nums">
        {{ formatPreviewFare(PREVIEW_TRIP.farePerPassengerPhp * PREVIEW_TRIP.passengers) }}
      </span>
    </div>

    <div class="mt-4 flex items-center">
      <AppPreviewPerson class="size-12" />
      <div class="ml-3 flex-1">
        <p class="text-base leading-5 font-bold text-neutral-950">{{ PREVIEW_DRIVERS[0].name }}</p>
        <p class="mt-0.5 text-[0.8125rem] leading-4 text-neutral-500">Tricycle</p>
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
  </div>
</template>
