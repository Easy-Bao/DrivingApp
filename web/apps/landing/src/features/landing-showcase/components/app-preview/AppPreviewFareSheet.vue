<script setup lang="ts">
import { computed } from 'vue'
import AppPreviewRoute from '@/features/landing-showcase/components/app-preview/AppPreviewRoute.vue'
import RollingFare from '@/features/landing-showcase/components/app-preview/RollingFare.vue'
import { PREVIEW_TRIP, type PreviewBeatId } from '@/features/landing-showcase/data/appPreview'

const props = defineProps<{
  beat: PreviewBeatId
}>()

const passengers = computed(() => (props.beat === 'route' ? 1 : PREVIEW_TRIP.passengers))
</script>

<template>
  <div class="px-5 pt-3 pb-6">
    <div class="mx-auto h-1 w-10 rounded-full bg-neutral-200" />

    <AppPreviewRoute class="mt-3.5 rounded-2xl bg-neutral-100 p-4" />

    <div class="mt-4 flex items-center justify-between">
      <div>
        <p class="text-[0.8125rem] leading-4 text-neutral-500">Total fare</p>
        <RollingFare :amount="PREVIEW_TRIP.farePerPassengerPhp * passengers" class="my-0.5" />
        <p class="text-[0.8125rem] leading-4 text-neutral-500">Pay your driver in cash</p>
      </div>
      <span class="rounded-xl bg-neutral-100 px-3.5 py-2 text-sm font-bold text-neutral-950">
        Details
      </span>
    </div>

    <div
      class="mt-4 flex items-center justify-between rounded-2xl bg-neutral-100 py-1.5 pr-1.5 pl-3.5 ring-inset transition-shadow duration-200"
      :class="passengers > 1 ? 'ring-2 ring-neutral-950' : 'ring-0 ring-transparent'"
    >
      <div>
        <p class="text-[0.8125rem] leading-4 text-neutral-500">Passengers</p>
        <p class="mt-0.5 text-sm leading-5 font-bold text-neutral-950">
          {{ passengers === 1 ? '1 person' : `${passengers} people` }}
        </p>
      </div>
      <div class="flex gap-1">
        <span class="grid size-12 place-items-center rounded-xl bg-white">
          <svg
            viewBox="0 0 24 24"
            class="w-5"
            :class="passengers > 1 ? 'text-neutral-950' : 'text-neutral-300'"
          >
            <path d="M5 12h14" stroke="currentColor" stroke-width="2" />
          </svg>
        </span>
        <span class="relative grid size-12 place-items-center rounded-xl bg-white">
          <svg viewBox="0 0 24 24" class="w-5 text-neutral-950">
            <path d="M5 12h14M12 5v14" stroke="currentColor" stroke-width="2" />
          </svg>
          <span v-if="beat === 'passengers'" class="preview-tap" />
        </span>
      </div>
    </div>

    <div
      class="relative mt-4 grid h-13 place-items-center rounded-xl bg-neutral-950 text-[0.9375rem] font-bold text-white transition-transform duration-150"
      :class="{ 'scale-[0.98]': beat === 'book' }"
    >
      Book
      <span v-if="beat === 'book'" class="preview-tap preview-tap-light" />
    </div>
  </div>
</template>
