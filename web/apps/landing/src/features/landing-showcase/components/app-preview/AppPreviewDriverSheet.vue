<script setup lang="ts">
import { computed } from 'vue'
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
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

const chosenName = computed(() => (props.beat === 'nearby' ? undefined : PREVIEW_DRIVERS[0].name))
const isRequested = computed(() => props.beat === 'requested')
</script>

<template>
  <div class="px-5 pt-6 pb-6">
    <div class="flex items-baseline justify-between">
      <p class="text-xl leading-6 font-bold tracking-[-0.01em] text-neutral-950">Nearby drivers</p>
      <p class="text-base font-bold text-neutral-950 tabular-nums">
        {{ formatPreviewFare(PREVIEW_TRIP.farePerPassengerPhp * PREVIEW_TRIP.passengers) }}
      </p>
    </div>
    <p class="mt-1 text-sm text-neutral-500">Select a driver to send your request.</p>

    <div class="-mx-2 mt-4">
      <div
        v-for="driver in PREVIEW_DRIVERS"
        :key="driver.name"
        class="relative flex h-[3.75rem] items-center rounded-2xl px-2 ring-inset transition-[background-color,box-shadow] duration-200"
        :class="
          driver.name === chosenName
            ? 'bg-neutral-100 ring-2 ring-neutral-950'
            : 'ring-0 ring-transparent'
        "
      >
        <AppPreviewPerson class="size-10" />
        <div class="ml-3 flex-1">
          <p class="text-sm leading-5 font-bold text-neutral-950">{{ driver.name }}</p>
          <p class="text-[0.8125rem] leading-4 text-neutral-500">{{ driver.distance }}</p>
        </div>
        <div class="mr-3 text-right">
          <p class="text-sm leading-5 font-bold text-neutral-950 tabular-nums">0/5</p>
          <p class="text-[0.8125rem] leading-4 text-neutral-500">on board</p>
        </div>
        <AppIllustration :name="driver.vehicle" class="h-8 w-9" />
        <span v-if="beat === 'chosen' && driver.name === chosenName" class="preview-tap" />
      </div>
    </div>

    <div
      class="relative mt-4 grid h-13 place-items-center rounded-xl text-[0.9375rem] font-bold transition-colors duration-200"
      :class="beat === 'chosen' ? 'bg-neutral-950 text-white' : 'bg-neutral-100 text-neutral-400'"
    >
      {{ isRequested ? 'Sending request…' : 'Request driver' }}
      <span v-if="isRequested" class="preview-tap" />
    </div>

    <div class="mt-4 grid grid-cols-2 text-center text-sm font-bold">
      <span class="text-neutral-500">Back to trip</span>
      <span class="text-[#c62828]">Cancel search</span>
    </div>
  </div>
</template>
